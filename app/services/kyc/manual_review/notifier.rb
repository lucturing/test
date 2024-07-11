module Kyc
  module ManualReview
    class Notifier
      attr_reader :account_application
      delegate :person_applications, :id, to: :account_application

      def initialize(account_application:)
        @account_application = account_application
      end

      def process(force_resend: false)
        return unless account_application.manual_review?

        # until i can find the source of these notifiers.
        return if account_application.created_at.before?(10.days.ago)
        RedisMutex.with_lock("#{self.class.name}.handle_manual_review.#{id}") do
          unless force_resend
            if account_application.reload.manual_review_mailers_sent_at.present?
              return true
            end
          end

          person_applications.map do |pa|
            notify_person_app(pa: pa, force_resend: force_resend)
          end

          if account_application.additional? &&
               account_application.result_account.present?
            account_application
              .result_account
              .users
              .map do |user|
                ActivityEvent.create(
                  user: user,
                  event:
                    Activity::AdditionalOwners::ManualReviewOwnerNotifier::EVENT,
                  meta: {
                    id: account_application.id
                  }
                )
              end
          end

          account_application.update(
            manual_review_mailers_sent_at: Time.current,
            send_manual_review_reminders_on: 3.days.from_now
          )
        end
      end

      def notify_person_app(pa:, force_resend: false)
        unless pa.awaiting_documentation || pa.manual_review?
          unless account_application.additional?
            DocumentationRequestMailer.partner_manual_review(
              user: pa.user,
              account_application: account_application
            ).deliver
          end
          return
        end

        doc_req =
          DocumentationRequest.find_or_initialize_by(user: pa.user, source: pa)
        return if doc_req.sent_at.present? unless force_resend

        doc_req.requested_documents =
          Kyc::ManualReview::OutcomeMapper.new(
            pa.kyc_datum.outcome_reasons.presence || []
          ).human_readable
        doc_req.internal_note =
          "Automatically triggered by manual review for PersonApplication #{pa.id}"

        Kyc::ManualReview::FileRequestGenerator.new(doc_req).process

        if doc_req.reload.file_request_link.present?
          DocumentationRequestMailer.application_manual_review(
            user: pa.user,
            doc_req: doc_req
          ).deliver

          doc_req.update(sent_at: Time.current)
        else
          SystemLog.create(
            source: doc_req,
            context: 'error',
            event: 'kyc_data_request_send',
            message:
              'Failed to process obtain file request link from Box.com integration',
            data: {
              person_application_ids: person_applications.map(&:id)
            }
          )
          raise SafeJobRetryError.new
        end
      end
    end
  end
end

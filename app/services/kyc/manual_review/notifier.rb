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
          if !force_resend && account_application.reload.manual_review_mailers_sent_at.present?
            return true
          end

          person_applications.map do |pa|
            notify_person_app(pa:, force_resend:)
          end

          if account_application.additional? &&
             account_application.result_account.present?
            account_application
              .result_account
              .users
              .map do |user|
                ActivityEvent.create(
                  user:,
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
              account_application:
            ).deliver
          end
          return
        end

        doc_req =
          DocumentationRequest.find_or_initialize_by(user: pa.user, source: pa)
        return if !force_resend && doc_req.sent_at.present?

        doc_req.requested_documents = [Kyc::ManualReview::DocRequestCopyGenerator.new(kyc_datum: pa.kyc_datum).email_copy]
        doc_req.internal_note =
          "Automatically triggered by manual review for PersonApplication #{pa.id}"

        DocumentationRequestMailer.application_manual_review(
          user: pa.user,
          doc_req:
        ).deliver

        doc_req.update(sent_at: Time.current)
      end
    end
  end
end

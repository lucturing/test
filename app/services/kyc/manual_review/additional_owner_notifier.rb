module Kyc
  module ManualReview
    class AdditionalOwnerNotifier
      attr_reader :account_application

      def initialize(account_application:)
        @account_application = account_application
      end

      def person_application
        @person_application ||= account_application.person_applications.first
      end

      def account
        @account ||= account_application.result_account
      end

      def documentation_request
        @documentation_request ||=
          DocumentationRequest.find_or_initialize_by(
            user: person_application.user,
            source: person_application
          )
      end

      def process(force_resend: false)
        return unless account_application.manual_review?

        RedisMutex.with_lock(
          "#{self.class.name}.handle_manual_review.#{account_application.id}"
        ) do
          if !force_resend && account_application.reload.manual_review_mailers_sent_at.present?
            return true
          end

          return if !force_resend && documentation_request.sent_at.present?

          if documentation_request.requested_documents.empty?
            documentation_request.requested_documents =
              [
                Kyc::ManualReview::DocRequestCopyGenerator.new(
                  kyc_datum: person_application.kyc_datum
                ).email_copy
              ]
          end
          if documentation_request.internal_note.blank?
            documentation_request.internal_note =
              "Automatically triggered by manual review for PersonApplication #{person_application.id}"
          end

          Kyc::ManualReview::FileRequestGenerator.new(documentation_request)
                                                 .process

          if documentation_request.reload.file_request_link.present?
            DocumentationRequestMailer.application_manual_review(
              user: person_application.user,
              doc_req: documentation_request
            ).deliver

            documentation_request.update(sent_at: Time.current)
          else
            SystemLog.create(
              source: documentation_request,
              context: 'error',
              event: 'kyc_data_request_send',
              message:
                'Failed to process obtain file request link from Box.com integration',
              data: {
                person_application_id: person_application.id
              }
            )
            raise SafeJobRetryError
          end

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

          account_application.update(
            manual_review_mailers_sent_at: Time.current,
            send_manual_review_reminders_on: 3.days.from_now
          )
        end
      end
    end
  end
end

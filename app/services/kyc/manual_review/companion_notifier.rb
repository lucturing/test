module Kyc
  module ManualReview
    class CompanionNotifier
      attr_reader :account_application

      def initialize(account_application:)
        @account_application = account_application
      end

      def person_application
        @person_application ||= account_application.person_applications.first
      end

      def companion
        @companion ||= person_application.user
      end

      def user
        @user ||= companion.host_user
      end

      def account
        @account ||= account_application.result_account
      end

      def documentation_request
        @documentation_request ||=
          DocumentationRequest.find_or_initialize_by(
            user:,
            source: person_application,
            companion:
          )
      end

      def process(force_resend: false)
        return unless account_application.manual_review?

        RedisMutex.with_lock(
          "#{self.class.name}.handle_manual_review.#{account_application.id}"
        ) do
          unless force_resend
            if account_application.reload.manual_review_mailers_sent_at.present?
              return true
            end
            return true if documentation_request.sent_at.present?
          end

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
            # send the email to each account owner
            account.owners.each do |owner|
              DocumentationRequestMailer.companion_manual_review(
                user: owner,
                companion:,
                doc_req: documentation_request
              ).deliver
            end
            # also send it to the companion
            DocumentationRequestMailer.companion_manual_review(
              user: companion,
              companion:,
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
                person_application_ids: person_applications.map(&:id)
              }
            )
            raise SafeJobRetryError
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

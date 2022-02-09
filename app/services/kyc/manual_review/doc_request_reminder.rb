module Kyc
  module ManualReview
    class DocRequestReminder
      class FatalError < StandardError
      end
      class RetriableError < StandardError
      end

      attr_reader :account_application

      def initialize(account_application:)
        @account_application = account_application
      end

      def process
        unless account_application
                 .documentation_requests
                 .where(reminder_sent_at: nil)
                 .any?(&:can_send_reminder?)
          return
        end

        awaiting_docs =
          account_application.person_applications.where(
            awaiting_documentation: true
          )
        not_awaiting_docs =
          account_application.person_applications.where(
            awaiting_documentation: false
          )

        awaiting_docs.each do |pa|
          doc_req = pa.documentation_request
          next if doc_req.reminder_sent_at?

          DocumentationRequestMailer.application_manual_review(
            user: pa.user,
            doc_req: doc_req,
            reminder: true
          ).deliver

          doc_req.update(reminder_sent_at: Time.current)
        end

        not_awaiting_docs.each do |pa|
          DocumentationRequestMailer.partner_manual_review(user: pa.user)
            .deliver
        end
      rescue DocumentationRequests::Folder::FetchError => e
        raise RetriableError, e
      rescue ArgumentError => e
        raise FatalError, e
      end
    end
  end
end

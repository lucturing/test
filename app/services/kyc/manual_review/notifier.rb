module Kyc
  module ManualReview
    class Notifier
      attr_reader :kyc_datum, :request

      delegate :person_application, to: :kyc_datum
      delegate :user, to: :person_application

      def initialize(kyc_datum, request)
        @kyc_datum = kyc_datum
      end

      def process
        RedisMutex.with_lock(
          "#{self.class.name}.handle_manual_review.#{kyc_datum.id}"
        ) do
          account_application = person_application.account_application

          return true if request.sent_at.present?

          Kyc::ManualReview::FileRequestGenerator.new(request).process

          if request.reload.file_request_link.present?
            DocumentationRequestMailer.application_manual_review(
              user: user,
              doc_req: request
            ).deliver
            request.update(sent_at: Time.current)
          else
            SystemLog.create(
              object: kyc_datum,
              context: 'error',
              event: 'kyc_data_request_send',
              message:
                'Failed to process obtain file request link from Box.com integration',
              data: {
                kyc_datum_id: kyc_datum.id,
                person_application_id: person_application.id,
                object_id: kyc_datum.object_id,
                outcome: kyc_datum.outcome
              }
            )
            return false
          end
          person_application.update(awaiting_documentation: true)
        end
      end
    end
  end
end

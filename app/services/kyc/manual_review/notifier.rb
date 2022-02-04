module Kyc
  module ManualReview
    class Notifier
      attr_reader :account_application, :kyc_datum_id

      def initialize(account_application:, kyc_datum_id:)
        @account_application = account_application
        @kyc_datum_id = kyc_datum_id
      end

      def kyc_datum
        @kyc_datum ||= ::KycDatum.find_by(id: kyc_datum_id)
      end

      def process
        RedisMutex.with_lock(
          "#{self.class.name}.handle_manual_review.#{account_application.id}"
        ) do
          if account_application.manual_review_mailers_sent_at.present?
            return true
          end

          pas =
            account_application.person_applications.where(
              awaiting_documentation: true
            )

          partner_pas =
            account_application.person_applications.where.not(
              id: pas.pluck(:id)
            )

          pas.map do |pa|
            doc_req = request(pa)
            next if doc_req.sent_at.present?

            Kyc::ManualReview::FileRequestGenerator.new(doc_req).process

            doc_req.reload

            if doc_req.file_request_link.present?
              DocumentationRequestMailer.application_manual_review(
                user: pa.user,
                doc_req: doc_req
              ).deliver

              doc_req.update(sent_at: Time.current)
            else
              SystemLog.create(
                object: doc_req,
                context: 'error',
                event: 'kyc_data_request_send',
                message:
                  'Failed to process obtain file request link from Box.com integration',
                data: {
                  person_application_id: person_application.id
                }
              )
              next
            end
          end

          partner_pas.map do |pa|
            DocumentationRequestMailer.partner_manual_review(user: pa.user)
              .deliver
          end

          account_application.update(
            manual_review_mailers_sent_at: Time.current
          )
        end
      end

      private

      def request(person_application)
        DocumentationRequest.find_or_initialize_by(
          user: person_application.user,
          source: person_application,
          requested_documents:
            Kyc::ManualReview::OutcomeMapper.new(kyc_datum.outcome_reasons)
              .human_readable,
          internal_note:
            "Automatically triggered by manual review for PersonApplication #{person_application.id}"
        )
      end
    end
  end
end

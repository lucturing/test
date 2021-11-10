module Kyc
  class Processor
    attr_reader :kyc_datum
    delegate :person_application, to: :kyc_datum
    delegate :user, to: :person_application

    def initialize(kyc_datum)
      @kyc_datum = kyc_datum
    end

    def process
      handle_manual_review if kyc_datum.manual_review?
    end

    private

    def handle_manual_review
      RedisMutex.with_lock(
        "#{self.class.name}.handle_manual_review.#{kyc_datum.id}"
      ) do
        unless request.save
          SystemLog.create(
            object: kyc_datum,
            context: 'error',
            event: 'kyc_data_processor_failed',
            message: 'Failed to process KycData',
            data: {
              kyc_datum_id: kyc_datum.id,
              person_application_id: person_application.id,
              object_id: kyc_datum.object_id,
              outcome: kyc_datum.outcome
            }
          )
          return false
        end

        return true if request.sent_at.present?

        Kyc::ManualReview::DocumentRequestor.new(request).process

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
      SystemLog.create(
        object: kyc_datum,
        context: 'info',
        event: 'kyc_data_processed',
        message: 'Successfully processed KycData',
        data: {
          kyc_datum_id: kyc_datum.id,
          person_application_id: person_application.id,
          object_id: kyc_datum.object_id,
          outcome: kyc_datum.outcome
        }
      )
    rescue RedisMutex::LockError
      SystemLog.create(
        object: kyc_datum,
        context: 'warn',
        message:
          "Attempted to process KycDatum ##{kyc_datum.id}, but could not obtain a lock within 1 second"
      )
    end

    def request
      @request ||=
        DocumentationRequest.new(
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

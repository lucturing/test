module Kyc
  class Processor
    attr_reader :kyc_datum
    delegate :person_application, to: :kyc_datum
    delegate :user, to: :person_application

    def initialize(kyc_datum)
      @kyc_datum = kyc_datum
    end

    def process
      return if kyc_datum.processed_at.present?
      handle_manual_review if kyc_datum.manual_review?
      kyc_datum.update(processed_at: Time.current)
    end

    private

    def handle_manual_review
      # spawn notifier jorb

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
      nil
    end

    def request
      @request ||=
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

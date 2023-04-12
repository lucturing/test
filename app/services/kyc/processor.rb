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
      Kyc::DenyList.new(user: user).process if kyc_datum.denied?

      mapped_status = Alloy::Utils.mapped_status(kyc_datum.outcome)
      unless person_application.kyc_status
        person_application.update(kyc_status: mapped_status)
      end

      unless person_application.initial_kyc_status
        person_application.update(initial_kyc_status: mapped_status)
      end

      unless person_application.kyced_at
        person_application.update(kyced_at: kyc_datum.created_at)
      end

      unless person_application.evaluation_id
        person_application.update(
          evaluation_id: kyc_datum&.alloy&.fetch('entity_token', nil)
        )
      end

      handle_manual_review if kyc_datum.manual_review?
      kyc_datum.update(processed_at: Time.current)
    end

    private

    def handle_manual_review
      Kyc::NotifierJob
        .set(wait_until: 2.minutes.from_now)
        .perform_later(
          account_application_id:
            person_application
              .account_applications
              .where(status: 'manual_review')
              .last
              .id
        )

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
      person_application.update(awaiting_documentation: true)
    end
  end
end

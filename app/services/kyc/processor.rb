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

      if person_application.kyc_model == Alloy::Utils::TP_MODEL
        person_application.update(kyc_status: kyc_datum.outcome)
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

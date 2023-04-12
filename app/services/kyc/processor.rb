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

      unless person_application.kyc_status
        if kyc_datum&.outcome == Alloy::Utils::APPROVED
          person -
            application.update(kyc_status: PersonApplication::APPROVED_STATUS)
          next
        elsif kyc_datum&.outcome == Alloy::Utils::DENIED
          person -
            application.update(kyc_status: PersonApplication::DENIED_STATUS)
          next
        elsif kyc_datum&.outcome == Alloy::Utils::MANUAL_REVIEW
          person -
            application.update(
              kyc_status: PersonApplication::MANUAL_REVIEW_STATUS
            )
          next
        end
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

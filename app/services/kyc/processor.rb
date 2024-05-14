module Kyc
  class Processor
    attr_reader :kyc_datum
    delegate :person_application, to: :kyc_datum
    delegate :user, to: :person_application

    def initialize(kyc_datum)
      @kyc_datum = kyc_datum
    end

    def process
      kyc_datum.reload
      return if kyc_datum.processed_at.present?
      if person_application.denied? || kyc_datum.denied?
        Kyc::DenyList.new(user: user).process
      end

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

      unless person_application.kyc_evaluation_token
        token =
          kyc_datum.alloy_full.dig('evaluation_token') ||
            kyc_datum.alloy_full.dig('table', 'evaluation_token')
        person_application.update(kyc_evaluation_token: token) if token
      end

      unless person_application.kyc_entity_token
        token =
          kyc_datum.alloy_full.dig('entity_token') ||
            kyc_datum.alloy_full.dig('table', 'entity_token')
        person_application.update(kyc_entity_token: token) if token
      end

      if person_application.manual_review? || kyc_datum.manual_review?
        handle_manual_review
      end
      kyc_datum.update(processed_at: Time.current)

      handle_companion_ofac_enrollment
    end

    def handle_companion_ofac_enrollment
      return unless user.is_a?(Companion) && person_application.approved?

      enrollment =
        target.monitoring_enrollments.create_or_find_by(
          owner: target,
          client: 'alloy',
          monitor_type: 'ofac'
        )

      return if enrollment.enrolled_at?
      enrollment.update(
        enrolled_at: Time.current,
        enrollment_id: kyc_datum.alloy_full&.dig('evaluation_token'),
        ref: person_application
      )
    end

    private

    def handle_manual_review
      person_application.update(awaiting_documentation: true)
      Kyc::NotifierJob
        .set(wait_until: 2.minutes.from_now)
        .perform_later(
          account_application_id:
            person_application
              .reload
              .account_applications
              .where.not(
                status: [
                  Treasury::Utils::APPROVED_STATUS,
                  Treasury::Utils::REJECTED_STATUS
                ]
              )
              .last
              .id
        )
    end
  end
end

module Alloy
  class OfacEnrollmentJob < ActiveJob::Base
    queue_as :low

    def perform(person_application_id:)
      person_application =
        ::PersonApplication.find_by(id: person_application_id)
      return unless person_application.present?

      user = person_application.user
      return unless user.present?

      enrollment =
        user.monitoring_enrollments.create_or_find_by(
          user: user,
          client: 'alloy',
          monitor_type: 'ofac'
        )

      return if enrollment.enrolled_at?

      entity_token =
        person_application.kyc_datum&.alloy_full&.fetch('entity_token', nil)
      unless entity_token
        raise SafeJobRetryError, 'Entity token not yet available'
      end

      response =
        ::Vault::Client
          .new(context: nil)
          .ofac_screening_api
          .enroll(person_application: person_application)

      if response.alloy_success?
        enrollment.update(
          enrolled_at: Time.current,
          enrollment_id: response.data['evaluation_token'],
          ref: person_application
        )
      else
        ErrorLog.create(
          data: {
            person_application_id: person_application.id,
            alloy_response: response.data.to_h
          },
          location: self.class,
          message: 'Did not receive a 201 response from Alloy'
        )
      end
    end
  end
end

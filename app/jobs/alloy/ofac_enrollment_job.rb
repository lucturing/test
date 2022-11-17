module Alloy
  class OfacEnrollmentJob < ActiveJob::Base
    queue_as :low

    def perform(person_application_id:)
      person_application = PersonApplication.find_by(id: person_application_id)
      return unless person_application.present?

      user = ::User.find_by(id: person_application.user_id)
      return unless user.present?

      existing_enrollment =
        user
          .monitoring_enrollments
          .where(client: 'alloy', ref: person_application)
          .first

      if existing_enrollment.present?
        return unless existing_enrollment.enrolled_at.nil?
      end

      enrollment =
        user.monitoring_enrollments.find_or_create_by!(
          user: user,
          client: 'alloy',
          ref: person_application,
          monitor_type: 'ofac'
        )

      return unless enrollment.present?

      response =
        Vault::Interfaces::Alloy::OfacScreening.new.enroll(
          person_application_id: person_application.id
        )

      return unless response

      return unless response.data['status_code'] == 201

      enrollment.update(
        enrolled_at: Time.now.utc,
        enrollment_id: response.data['evaluation_token']
      )
    end
  end
end

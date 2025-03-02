module PersonApplications
  module Kyc
    class OfacEnroller
      attr_reader :person_application

      def initialize(person_application:)
        @person_application = person_application
      end

      def target
        @target ||= person_application.user
      end

      def process
        return unless person_application.present? && target.present?

        enrollment =
          target.monitoring_enrollments.create_or_find_by(
            owner: target,
            client: 'alloy',
            monitor_type: 'ofac'
          )

        return if enrollment.enrolled_at?

        if person_application.kyced_parent
          existing_enrollment = person_application.kyced_parent.user.monitoring_enrollments.last
          if existing_enrollment.enrolled_at
            enrollment.update(
              enrolled_at: existing_enrollment.enrolled_at,
              enrollment_id: existing_enrollment.enrollment_id
            )
            return true
          end
        end

        entity_token = person_application.alloy_entity_token

        # If we don't yet have KYC data synced down, try querying for it
        if entity_token.blank?
          ::Kyc::Sync.new(person_application_id: person_application.external_id)
                     .process
          count = 0

          # wait a second, then check up to 5 times to see if the data synced
          while entity_token.blank? && count < 5
            sleep 1 unless Rails.env.test?
            entity_token = person_application.reload.alloy_entity_token
            count += 1
          end
        end

        unless entity_token
          return true if ENV['SERVER_ENV'] == 'preprod'

          raise SafeJobRetryError, 'Entity token not yet available'
        end

        response =
          ::Vault::Client
          .new(context: nil)
          .ofac_screening_api
          .enroll(data: enrollment_data, entity_token:)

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

      def enrollment_data
        if target.is_a?(User)
          {
            email_address: target.email,
            name_first: target.legal_first_name || target.first_name,
            name_last: target.last_name,
            address_line_1: target.profile.street_address_1,
            address_line_2: target.profile.street_address_2,
            address_city: target.profile.city,
            address_state: target.profile.state,
            address_postal_code: target.profile.zipcode,
            document_ssn_last4: target.profile.ssn_last_4,
            birth_date: target.profile.date_of_birth,
            phone_number: target.phone_number,
            address_country_code: 'US'
          }
        else
          {
            email_address: target.email,
            name_first: target.legal_first_name || target.first_name,
            name_last: target.last_name,
            address_line_1: target.street_address_1,
            address_line_2: target.street_address_2,
            address_city: target.city,
            address_state: target.state,
            address_postal_code: target.zipcode,
            birth_date: target.date_of_birth,
            phone_number: target.phone_number,
            address_country_code: 'US'
          }
        end
      end
    end
  end
end

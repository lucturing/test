module PersonApplications
  module Kyc
    module ZetaAlloy
      class OfacEnroller
        attr_reader :person_application

        def initialize(person_application:)
          @person_application = person_application
        end

        def process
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

          entity_token = person_application.alloy_entity_token

          # If we don't yet have KYC data synced down, try querying for it
          if entity_token.blank?
            ::Kyc::Sync.new(
              person_application_id: person_application.external_id
            ).process
            count = 0

            # wait a second, then check up to 5 times to see if the data synced
            while entity_token.blank? && count < 5
              sleep 1 unless Rails.env.test?
              entity_token = person_application.reload.alloy_entity_token
              count += 1
            end
          end

          unless entity_token
            if ENV['SERVER_ENV'] == 'preprod'
              return true
            else
              raise SafeJobRetryError, 'Entity token not yet available'
            end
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
  end
end

module Vault
  module Interfaces
    module Alloy
      class OfacScreening < Base
        RESOURCE = '/v1/evaluations'

        def enroll(person_application:)
          entity_token = person_application.kyc_datum.alloy_full['entity_token']
          if entity_token.blank?
            raise ArgumentError,
                  "Cannot enroll PersonApplication #{person_application.id} without an Alloy entity token"
          end

          client.post(
            resource: RESOURCE,
            username: ENV.fetch('OFAC_WORKFLOW_TOKEN'),
            password: ENV.fetch('OFAC_WORKFLOW_SECRET'),
            headers: {
              'alloy-entity-token' => entity_token.to_s
            },
            data: {
              email_address: person_application.user.email,
              name_first:
                person_application.user.profile.legal_first_name ||
                  person_application.user.first_name,
              name_last: person_application.user.last_name,
              address_line_1: person_application.user.profile.street_address_1,
              address_line_2: person_application.user.profile.street_address_2,
              address_city: person_application.user.profile.city,
              address_state: person_application.user.profile.state,
              address_postal_code: person_application.user.profile.zipcode,
              document_ssn_last4: person_application.user.profile.ssn_last_4,
              birth_date: person_application.user.profile.date_of_birth,
              phone_number: person_application.user.phone_number,
              address_country_code: 'US'
            }
          )
        end
      end
    end
  end
end

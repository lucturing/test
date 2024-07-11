module PersonApplications
  module Kyc
    module Models
      class CompanionEntityProfile
        attr_reader :person_application

        def initialize(person_application:)
          @person_application = person_application
        end

        def companion
          @companion ||= person_application.user
        end

        def to_h
          d = {
            email_address: companion.email,
            name_first: companion.first_name,
            name_last: companion.last_name,
            address_line_1: companion.street_address_1,
            address_line_2: companion.street_address_2,
            address_city: companion.city,
            address_state: companion.state,
            address_postal_code: companion.zipcode,
            birth_date: companion.date_of_birth,
            phone_number: companion.phone_number,
            address_country_code: 'US'
          }

          d
        end
      end
    end
  end
end

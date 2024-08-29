module PersonApplications
  module Kyc
    module Models
      class EntityProfile
        attr_reader :person_application

        delegate :user, to: :person_application

        def initialize(person_application:)
          @person_application = person_application
        end

        def to_h
          last_ip = user.last_ip || user.onboarding_partner&.last_ip
          d = {
            email_address: user.email,
            name_first: user.legal_first_name || user.first_name,
            name_last: user.last_name,
            address_line_1: user.profile.street_address_1,
            address_line_2: user.profile.street_address_2,
            address_city: user.profile.city,
            address_state: user.profile.state,
            address_postal_code: user.profile.zipcode,
            address_country_code: 'US',
            phone_number: user.phone_number,
            birth_date: user.profile.date_of_birth,
            document_ssn: user.profile.ssn_token,
            document_ssn_last4: user.profile.ssn_last_4,
            ip_address_v4: ENV['SERVER_ENV'] == 'preprod' ? '127.0.0.1' : last_ip
          }

          # optional mailing address
          if user.profile.mailing_street_address_1.present?
            d[:addresses] = [
              {
                line_1: user.profile.mailing_street_address_1,
                line_2: user.profile.mailing_street_address_2,
                city: user.profile.mailing_city,
                state: user.profile.mailing_state,
                postal_code: user.profile.mailing_zipcode,
                country_code: 'US',
                type: 'secondary'
              }
            ]
          end

          d
        end
      end
    end
  end
end

# optional = {
#         address_line_2
#         address_country_code
#         alt_phone_number
#         ip_address_v4
#         ip_address_v6
#         addresses: [{
#           line_1
#           city
#           state
#           postal_code
#           type
#           line_2
#           country_code
#         }]
#         transaction: {
#           shipping_address: {
#             address_line_1
#             address_line_2
#             address_city
#             address_state
#             address_postal_code
#             address_country_code
#           }
#           billing_address: {
#             address_line_1
#             address_line_2
#             address_city
#             address_state
#             address_postal_code
#             address_country_code
#           }
#         }
#         name_prefix
#         name_middle
#         name_suffix
#         document_ssn #full social security number
#         document_license #drivers license number
#         document_license_state #US state of issue
#         gender
#         document_ssn_last4 #string, last 4 digits
#         document_passport # string, passport id#
#         document_passport_expiry_date
#         document_passport_nationality
#         account_evidence_type
#         device_evidence_type
#         comment
#         account_comment
#         device_comment
#         iovation
#         iovation_blackbox
#         alloy_cookie
#         surescore
#         socure_session_id
#         partner_id
#         business_name
#         business_address_country_code
#         user_consent
#       }

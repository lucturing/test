module PersonApplications
  module Kyc
    module ZetaAlloy
      class Creator
        attr_reader :person_application

        alias app person_application
        delegate :user, to: :app

        def initialize(person_application:)
          @person_application = person_application
        end

        def process
          if response.data['evaluation_token'].present?
            app.update(
              kyced_at: Time.current,
              kyc_evaluation_token: response.data['evaluation_token'],
              kyc_entity_token: response.data['entity_token']
            )

            Responders::Success.new(person_application: app, response: response)
              .process
          else
            Responders::Error.new(person_application: app, response: response)
              .process
          end
        end

        def response
          @response ||=
            client.create_evaluation(
              data: params,
              model: Alloy::Utils::ZETA_MODEL,
              proxy: true
            )
        end

        def client
          @client ||= Vault::Client.new.alloy_evaluation_api
        end

        def params
          return @params if @params
          @params ||=
            {
              email_address: app.user.email,
              name_first: user.profile.legal_first_name || user.first_name,
              name_last: user.last_name,
              address_line_1: person_application.user.profile.street_address_1,
              address_line_2: person_application.user.profile.street_address_2,
              address_city: person_application.user.profile.city,
              address_state: person_application.user.profile.state,
              address_postal_code: person_application.user.profile.zipcode,
              address_country_code: 'US',
              phone_number: user.phone_number,
              birth_date: user.profile.date_of_birth,
              document_ssn: user.profile.ssn_token,
              document_ssn_last4: user.profile.ssn_last_4,
              ip_address_v4: user.last_ip
            }
          if user.profile.mailing_street_address_1.present?
            @params[:addresses] = [
              {
                line_1:
                  person_application.user.profile.mailing_street_address_1,
                line_2:
                  person_application.user.profile.mailing_street_address_2,
                city: person_application.user.profile.mailing_city,
                state: person_application.user.profile.mailing_state,
                postal_code: person_application.user.profile.mailing_zipcode,
                country_code: 'US',
                type: 'secondary'
              }
            ]
          end
          @params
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

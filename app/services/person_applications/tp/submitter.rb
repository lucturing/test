module PersonApplications
  module Tp
    class Submitter
      REQUIRED_FIELDS = %i[
        tin
        physical_address
        phone_number
        last_name
        first_name
        email_address
        date_of_birth
        citizenship
      ]

      REQUIRED_COMPANION_FIELDS = %i[
        physical_address
        phone_number
        last_name
        first_name
        email_address
        date_of_birth
      ]

      attr_reader :person_application, :errors
      delegate :user, to: :person_application

      def initialize(person_application:)
        @person_application = person_application
        @errors = []
      end

      def success?
        person_application&.external_id.present?
      end

      def process
        validate
        return false if errors.present?
        person_application.submitted_payload = submissions_params
        if response.success? && response.data&.id
          person_application.update(
            submitted_at: Time.current,
            external_id: response.data.id
          )
        else
          person_application.update(submitted_at: Time.current)
          @errors << "Received Treasury error: #{response.data&.errors}"
          ErrorLog.create(
            data: {
              errors: errors,
              response: response.data.to_json
            },
            source: person_application,
            location: "#{self.class}#process",
            message:
              "Encountered errors while submitting PersonApplication #{person_application.id}"
          )
        end
      end

      def response
        @response ||=
          person_application.vault_client.person_application_api.create(
            params: submission_params,
            proxy: true
          )
      end

      def validate
        required_fields =
          user.is_a?(Companion) ? REQUIRED_COMPANION_FIELDS : REQUIRED_FIELDS
        required_fields.map do |field|
          if submission_params[field].in?([nil, '', {}])
            @errors << "#{field} must be present"
          end
        end
      end

      def submission_params
        @submission_params ||=
          user.is_a?(Companion) ? companion_params : user_params
      end

      def user_params
        last_ip = user.last_ip || user.onboarding_partner&.last_ip
        last_ip = nil if last_ip == '127.0.0.1' # TP will not accept this

        params = {
          citizenship: user.profile.citizenship,
          date_of_birth: user.profile.date_of_birth,
          email_address: user.email,
          first_name: user.legal_first_name || user.first_name,
          last_name: user.last_name,
          middle_name: nil,
          phone_number: user.phone_number,
          physical_address: {
            street_line_1: user.profile.street_address_1,
            street_line_2: user.profile.street_address_2,
            city: user.profile.city,
            state: user.profile.state,
            postal_code: user.profile.zipcode
          },
          tin: user.profile.ssn_token,
          userdata: {
            user_id: user.id
          },
          bankdata: {
            ip_address: ENV['SERVER_ENV'] == 'preprod' ? '127.0.0.1' : last_ip
          }
        }

        if user.profile.mailing_street_address_1.present?
          params[:mailing_address] = {
            street_line_1: user.profile.mailing_street_address_1,
            street_line_2: user.profile.mailing_street_address_2,
            city: user.profile.mailing_city,
            state: user.profile.mailing_state,
            postal_code: user.profile.mailing_zipcode
          }
        end
        params
      end

      def companion_params
        {
          citizenship: 'US',
          date_of_birth: user.date_of_birth,
          email_address: user.email,
          first_name: user.first_name,
          last_name: user.last_name,
          middle_name: nil,
          phone_number: user.phone_number,
          physical_address: {
            street_line_1: user.street_address_1,
            street_line_2: user.street_address_2,
            city: user.city,
            state: user.state,
            postal_code: user.zipcode
          },
          mailing_address: {
            street_line_1: user.mailing_street_address_1,
            street_line_2: user.mailing_street_address_2,
            city: user.mailing_city,
            state: user.mailing_state,
            postal_code: user.mailing_zipcode
          }
        }
      end
    end
  end
end

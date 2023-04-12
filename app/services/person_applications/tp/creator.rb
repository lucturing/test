module PersonApplications
  module Tp
    class Creator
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

      attr_reader :person_application, :submission_params, :errors

      alias app person_application
      delegate :user, to: :app

      def initialize(person_application:)
        @person_application = person_application
        @errors = []
      end

      def process
        return false if app.external_id
        return false unless valid_for_submission?
        store_legal_first_name

        if response.success? && response.data&.id
          app.update(submitted_at: Time.current, external_id: response.data.id)
        else
          app.update(submitted_at: Time.current)
          errors << "Received Treasury error: #{response.data.to_h.to_json}"
          raise ::Treasury::Errors::PersonApplicationError.new,
                response.data.to_h
        end
      ensure
        if errors.present?
          ErrorLog.create(
            data: errors,
            source: app,
            location: "#{self.class}#process",
            message:
              "Encountered errors while submitting PersonApplication for User ##{user.id}"
          )
        end
      end

      def store_legal_first_name
        return if user.profile.legal_first_name.present?
        user.profile.update(legal_first_name: user.first_name)
      end

      def valid_for_submission?
        REQUIRED_FIELDS.map do |field|
          if submission_params[field].in?([nil, '', {}])
            errors << "#{field} must be present"
          end
        end
        !errors.present?
      end

      def response
        @response ||=
          client.person_application_api.create(
            params: submission_params,
            proxy: true
          )
      end

      def client
        @client ||= Vault::Client.new(context: app.bank_client)
      end

      def submission_params
        return @submission_params if @submission_params
        @submission_params = {
          citizenship: user.profile.citizenship,
          date_of_birth: user.profile.date_of_birth,
          email_address: user.email,
          first_name: user.profile.legal_first_name || user.first_name,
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
            ip_address: user.last_ip || user.onboarding_partner&.last_ip
          }
        }

        if user.profile.mailing_street_address_1.present?
          @submission_params[:mailing_address] = {
            street_line_1: user.profile.mailing_street_address_1,
            street_line_2: user.profile.mailing_street_address_2,
            city: user.profile.mailing_city,
            state: user.profile.mailing_state,
            postal_code: user.profile.mailing_zipcode
          }
        end

        @submission_params
      end
    end
  end
end

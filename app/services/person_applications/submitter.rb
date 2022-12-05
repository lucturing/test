module PersonApplications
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

    attr_reader :pa, :submission_params, :errors, :response

    delegate :user, to: :pa

    def initialize(person_application:)
      @pa = person_application
      @errors = []
      build_submission_params
    end

    def client
      @client ||= Vault::Client.new(context: pa.bank_client)
    end

    def store_legal_first_name
      return if user.profile.legal_first_name.present?
      user.profile.update(legal_first_name: user.first_name)
    end

    def process
      return false if pa.external_id
      return false unless valid_for_submission?
      store_legal_first_name
      @response =
        client.person_application_api.create(
          params: submission_params,
          proxy: needs_proxy?
        )
      if response.success? && response.data&.id
        puts response.data.id
        pa.update(submitted_at: Time.current, external_id: response.data.id)
      else
        pa.update(submitted_at: Time.current)
        errors << "Received Treasury error: #{response.data.to_h.to_json}"
        raise ::Treasury::Errors::PersonApplicationError.new(response.data.to_h)
      end
    ensure
      if errors.present?
        ErrorLog.create(
          data: errors,
          source: pa,
          location: "#{self.class}#process",
          message:
            "Encountered errors while submitting PersonApplication for User ##{user.id}"
        )
      end
    end

    def valid_for_submission?
      REQUIRED_FIELDS.map do |field|
        if submission_params[field].in?([nil, '', {}])
          errors << "#{field} must be present"
        end
      end
      !errors.present?
    end

    def build_submission_params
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
        tin: tin,
        userdata: {
          user_id: user.id
        },
        bankdata: {
          ip_address: user.last_ip || user.partner&.last_ip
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

    def needs_proxy?
      !tin.match? /\d{9}/
    end

    def tin
      @tin ||=
        user.profile.ssn_token ||
          user.profile.decrypted_ssn(
            decrypter: Admin.system_account,
            reason: 'Person Application submittal'
          )
    end
  end
end

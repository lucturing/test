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

    attr_reader :pa, :submission_params

    delegate :user, to: :pa

    def initialize(person_application:, submission_params: nil)
      @pa = person_application
      @submission_params = submission_params
      build_submission_params
    end

    def client
      @client ||= Vault::Client.new(context: pa.bank_client)
    end

    def process
      return false if pa.external_id
      return false unless valid_for_submission?
      response = client.person_application_api.create(params: submission_params)
      if response.success? && response.data&.id
        pa.update(submitted_at: Time.current, external_id: response.data.id)
      else
        pa.update(submitted_at: Time.current)
        raise ::Treasury::Errors::PersonApplicationError.new(response.data.to_h)
      end
    end

    def valid_for_submission?
      errors = []
      REQUIRED_FIELDS.map do |field|
        errors << field if submission_params[field].in?([nil, '', {}])
      end
      !errors.present?
    end

    def build_submission_params
      @submission_params ||=
        {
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
          tin: get_tin,
          userdata: { user_id: user.id }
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

    def get_tin
      case pa.bank_client
      when Vault::Client::TP_MISER_KEY
        user.profile.decrypted_ssn(
          decrypter: Admin.system_account,
          reason: 'Person Application submittal'
        )
      when Vault::Client::TP_FBO_KEY
        user.profile.ssn_token.presence ||
          TokenId.tokenize(
            user.profile.decrypted_ssn(
              decrypter: Admin.system_account,
              reason: 'Person Application submittal'
            )
          )
      end
    end
  end
end

module Treasury
  class PersonApplication < Base
    RESOURCE = '/apply/person_application'

    attr_reader :response

    def retrieve(id:)
      unless id
        raise ::Treasury::Errors::PersonApplicationError.new(
                "Cannot retrieve a PersonApplication for id #{id}"
              )
      end
      @response = client.get(resource: RESOURCE + "/#{id}")
      if response.success?
        response.data
      else
        raise ::Treasury::Errors::PersonApplicationError.new(
                "Cannot retrieve a PersonApplication for id #{id}"
              )
      end
    end

    def create_from_user(user:)
      @response = client.post(resource: RESOURCE, data: params_from_user(user))
      if response.success?
        user.update(tp_id: response.data.id)
      else
        raise ::Treasury::Errors::PersonApplicationError.new(response.data)
      end
    end

    def params_from_user(user)
      params = {
        citizenship: user.profile.citizenship,
        date_of_birth: user.profile.date_of_birth,
        email_address: user.email,
        first_name: user.profile.legal_first_name || user.first_name,
        last_name: user.last_name,
        middle_name: nil,
        occupation: user.profile.occupation,
        phone_number: user.phone_number,
        physical_address: {
          street_line_1: user.profile.street_address_1,
          street_line_2: user.profile.street_address_2,
          city: user.profile.city,
          state: user.profile.state,
          postal_code: user.profile.zipcode
        },
        tin:
          user.profile.decrypted_ssn(
            decrypter: Admin.system_account,
            reason: 'Person Application submittal'
          ),
        userdata: { user_id: user.id }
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

      errors = []
      %i[
        tin
        physical_address
        phone_number
        last_name
        first_name
        email_address
        date_of_birth
        citizenship
      ].map { |field| errors << field if params[field].in?([nil, '', {}]) }
      if errors.present?
        raise ::Treasury::Errors::PersonApplicationError.new(
                "#{
                  errors.map(&:to_s).map(&:humanize).join(', ')
                } must be present"
              )
      end
      params
    end
  end
end

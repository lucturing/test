module Treasury
  class PersonApplication < Base
    RESOURCE = '/apply/person_application'

    attr_reader :id

    def initialize(id: nil)
      @id = id
    end

    def retrieve
      unless id
        raise PersonApplicationError.new(
                "Cannot retrieve a PersonApplication for id #{id}"
              )
      end
      client.get(resource: RESOURCE + "/#{id}")
    end

    def create_from_user(user:)
      response = client.post(resource: RESOURCE, data: params_from_user(user))
      if response.success?
        response.body
      else
        raise PersonApplicationError.new(response.errors)
      end
    end

    def address_from_user(user)
      {
        street_line_1: user.profile.street_address_1,
        street_line_2: user.profile.street_address_2,
        city: user.profile.city,
        state: user.profile.state,
        #US State - 2 letter abbr.
        postal_code: user.profile.zipcode
      }
    end

    def params_from_user(user)
      params = {
        bankdata: {},
        citizenship: user.profile.citizenship,
        # 2 char ISO country code
        date_of_birth: user.profile.date_of_birth,
        email_address: user.email,
        first_name: user.first_name,
        last_name: user.last_name,
        mailing_address: {},
        middle_name: nil,
        occupation: user.profile.occupation,
        phone_number: user.phone_number,
        physical_address: {},
        tin:
          user.profile.decrypted_ssn(
            decrypter: Admin.system_account,
            reason: 'Person Application submittal'
          ) # SSN or IRS tax ID number
      }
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
      ].map { |field| errors << field if params[field].in?[nil, '', {}] }
      if errors.present?
        raise PersonApplicationError.new("#{errors.join(', ')} must be present")
      end
    end
  end
end

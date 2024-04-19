module Companions
  class ProfileValidator
    attr_reader :first_name,
                :last_name,
                :date_of_birth,
                :email,
                :phone_number,
                :street_address_1,
                :street_address_2,
                :city,
                :state,
                :zipcode,
                :ssn_token,
                :ssn_last_4,
                :errors

    def initialize(
      first_name:,
      last_name:,
      date_of_birth:,
      email:,
      phone_number:,
      street_address_1:,
      street_address_2:,
      city:,
      state:,
      zipcode:,
      ssn_token:,
      ssn_last_4:
    )
      @first_name = first_name
      @last_name = last_name
      @date_of_birth =
        date_of_birth.is_a?(String) ? Date.parse(date_of_birth) : date_of_birth
      @email = email
      @phone_number = phone_number
      @street_address_1 = street_address_1
      @street_address_2 = street_address_2
      @city = city
      @state = state
      @zipcode = zipcode
      @errors = []
      process
    end

    def process
      validate_profile_info
      validate_dob
      validate_ssn
      validate_address_info
    end

    def validate_dob
      # allow 13+
      if date_of_birth.before?(13.years.ago.to_date)
        errors << {
          date_of_birth: 'You must be at least 13 years or older to be added.'
        }
      end
    end

    def validate_ssn
      is_adult = date_of_birth.before?(18.years.ago.to_date)

      if is_adult
        if ssn_token.nil?
          errors << {
            date_of_birth: 'Adult companions require an SSN to continue.'
          }
        end
      else
        if ssn_last_4.nil?
          errors << {
            date_of_birth:
              'Companions under 18 require the last 4 of their SSN.'
          }
        end
      end
    end

    def validate_profile_info
      first_name_validator = Users::NameValidator.new(first_name.to_s)
      if first_name_validator.invalid?
        errors << {
          first_name:
            "Sorry, your first name #{first_name_validator.error_message}."
        }
      end

      last_name_validator = Users::NameValidator.new(last_name.to_s)
      if last_name_validator.invalid?
        errors << {
          last_name:
            "Sorry, your last name #{last_name_validator.error_message}."
        }
      end

      email_validator = Users::EmailValidator.new(email.to_s)
      if email_validator.invalid?
        errors << {
          email: "Sorry, your email #{email_validator.error_message}."
        }
      end

      if phone_number.nil? || phone_number.length != 10
        errors << {
          phone_number: 'Your phone number must be ten digits in length.'
        }
      end
    end

    def validate_address_info
      street_1_validator = ::Address::NameValidator.new(street_line_1.to_s)
      unless street_1_validator.valid?
        errors << {
          street_address_1:
            "Your street address #{street_1_validator.error_message}."
        }
      end

      street_2_validator = ::Address::NameValidator.new(street_line_2.to_s)
      if street_line_2.present? && !street_2_validator.valid?
        errors << {
          street_address_2:
            "Your street address #{street_2_validator.error_message}."
        }
      end

      city_validator = ::Address::NameValidator.new(city.to_s, type: :city)
      unless city_validator.valid?
        errors << { city: "Your city name #{city_validator.error_message}." }
      end

      state_validator = ::Address::NameValidator.new(state.to_s, type: :state)
      unless state_validator.valid?
        errors << {
          state: "Your state abbreviation #{state_validator.error_message}."
        }
      end

      zip_validator = ::Address::NameValidator.new(zipcode.to_s, type: :zipcode)
      unless zip_validator.valid?
        errors << { zipcode: "Your zip code #{zip_validator.error_message}." }
      end
    end
  end
end

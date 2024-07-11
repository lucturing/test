module Companions
  class ProfileValidator
    attr_reader :account,
                :first_name,
                :last_name,
                :date_of_birth,
                :email,
                :phone_number,
                :street_address_1,
                :street_address_2,
                :city,
                :state,
                :zipcode,
                :errors

    def initialize(
      account:,
      first_name:,
      last_name:,
      date_of_birth:,
      email:,
      phone_number:,
      street_address_1:,
      city:, state:, zipcode:, street_address_2: nil
    )
      @account = account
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
      validate_address_info
      validate_address_match
    end

    def validate_dob
      return unless date_of_birth.after?((13.years.ago - 1.day).to_date)

      errors << {
        date_of_birth: 'You must be at least 13 years or older to be added.'
      }
    end

    def is_adult?
      date_of_birth.after?((18.years.ago - 1.day).to_date)
    end

    def is_minor?
      date_of_birth.after?((13.years.ago - 1.day).to_date) && !is_adult?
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

      return unless phone_number.nil? || phone_number.length != 10

      errors << {
        phone_number: 'Your phone number must be ten digits in length.'
      }
    end

    def validate_address_info
      street_1_validator = ::Address::NameValidator.new(street_address_1.to_s)
      unless street_1_validator.valid?
        errors << {
          street_address_1:
            "Your street address #{street_1_validator.error_message}."
        }
      end

      street_2_validator = ::Address::NameValidator.new(street_address_2.to_s)
      if street_address_2.present? && !street_2_validator.valid?
        errors << {
          street_address_2:
            "Your street address #{street_2_validator.error_message}."
        }
      end

      city_validator = ::Address::NameValidator.new(city.to_s, type: :city)
      errors << { city: "Your city name #{city_validator.error_message}." } unless city_validator.valid?

      state_validator = ::Address::NameValidator.new(state.to_s, type: :state)
      unless state_validator.valid?
        errors << {
          state: "Your state abbreviation #{state_validator.error_message}."
        }
      end

      zip_validator = ::Address::NameValidator.new(zipcode.to_s, type: :zipcode)
      return if zip_validator.valid?

      errors << { zipcode: "Your zip code #{zip_validator.error_message}." }
    end

    def validate_address_match
      # return unless is_minor?

      # most_likely_guardian = account.owners.select do |owner|
      #   owner.profile.zipcode.to_s.strip == zipcode.to_s.strip
      # end.first

      # guardian_error = {
      #   guardian_address:
      #     "Sorry, we cannot add #{first_name} to #{account.team.name}."
      # }

      # unless most_likely_guardian
      #   errors << guardian_error
      #   return
      # end

      # unless most_likely_guardian.profile.city.to_s.strip.downcase == city.to_s.strip.downcase
      #   errors << guardian_error
      #   return
      # end
      # unless most_likely_guardian.profile.state.to_s.strip.downcase == state.to_s.strip.downcase
      #   errors << guardian_error
      #   return
      # end

      # host_add = "#{most_likely_guardian.profile.street_address_2.to_s.strip.downcase}#{street_address_2.to_s.strip.downcase}"
      # comp_add = "#{street_address_1.to_s.strip.downcase}#{street_address_2.to_s.strip.downcase}"

      # # all numbers must match exactly
      # unless host_add.gsub(/\D/, '') == comp_add.gsub(/\D/, '')
      #   errors << guardian_error
      #   return
      # end

      # distance = Comparators::String.levenshtein(host_add, comp_add)
      # return unless distance.to_f / [comp_add.length, host_add.length].max > Comparators::String::MAX_DISTANCE_PERC

      # errors << guardian_error
    end
  end
end

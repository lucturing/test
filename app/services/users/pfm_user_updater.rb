module Users
  class PfmUserUpdater
    attr_reader :user, :pfm_user, :first_name, :last_name, :email, :phone_number
    attr_accessor :errors

    def initialize(
      user:,
      first_name: nil,
      last_name: nil,
      email: nil,
      phone_number: nil
    )
      @user = user
      @pfm_user = user.pfm_user
      @first_name = first_name&.strip&.remove_smart_quotes
      @last_name = last_name&.strip&.remove_smart_quotes
      @email = email&.strip&.presence
      @phone_number = phone_number&.gsub(/\D+/, '')&.presence
      @errors = []
    end

    def valid_params?
      validate_params!
      errors.blank?
    end

    def process
      return false unless valid_params?

      pfm_user
        .update(
          {
            first_name: first_name,
            last_name: last_name,
            email: email,
            phone_number: phone_number
          }.compact
        )
        .tap { |success| errors += pfm_user.errors unless success }
    end

    def validate_params!
      @validate_params ||=
        begin
          validate_name_fields
          validate_email
          validate_phone_number
        end
    end

    private

    def validate_phone_number
      return if phone_number.nil?

      if phone_number.length != 10
        errors << {
          phone_number: 'Your phone number must be ten digits in length.'
        }
      end

      if PfmUser
           .where(phone_number: phone_number)
           .where.not(id: pfm_user.id)
           .map(&:user)
           .present?
        errors << { phone_number: 'That phone number is already in use.' }
      end

      if Invitation.unclaimed.where(phone_number: phone_number).exists?
        errors << {
          phone_number: 'That phone number has an unclaimed invitation.'
        }
      end
    end

    def validate_email
      return if email.nil? || pfm_user.email == email

      email_validator = Users::EmailValidator.new(email)
      if email_validator.invalid?
        errors << {
          email: "Sorry, your email #{email_validator.error_message}."
        }
      end

      if PfmUser
           .where(email: email)
           .where.not(id: pfm_user.id)
           .map(&:user)
           .present?
        errors << { email: 'That email address is already in use.' }
      end

      if Invitation.unclaimed.where(email: email).exists?
        errors << { email: 'An invitation for that email already exists.' }
      end
    end

    def validate_name_fields
      first_name_validator = Users::NameValidator.new(first_name)
      if !first_name.nil? && first_name_validator.invalid?
        errors << {
          first_name:
            "Sorry, your first name #{first_name_validator.error_message}."
        }
      end

      last_name_validator = Users::NameValidator.new(last_name)
      if !last_name.nil? && last_name_validator.invalid?
        errors << {
          last_name:
            "Sorry, your last name #{last_name_validator.error_message}."
        }
      end
    end
  end
end

module Users
  class ProfileUpdater
    MAILING_FIELDS = %i[
      mailing_street_address_1
      mailing_street_address_2
      mailing_city
      mailing_state
      mailing_zipcode
    ]
    PHYSICAL_FIELDS = %i[street_address_1 street_address_2 city state zipcode]
    SSN_FIELDS = %i[ssn ssn_last_4 ssn_token]
    attr_reader :user, :params, :errors, :skip_address_verify

    def initialize(user:, params: {})
      @user = user
      @params = OpenStruct.new(params)
      @skip_address_verify = @params.skip_address_verify
      @errors = []
    end

    def process
      return false unless valid_params?

      update_address_fields

      # TODO: Needs updated for the Zetaverse
      if params.anniversary.present?
        user.profile.update(anniversary: params.anniversary)
        user.partner&.profile&.update(anniversary: params.anniversary)
      end

      if params.date_of_birth.present?
        user.profile.update(date_of_birth: params.date_of_birth)
      end

      update_ssn_fields if params.to_h.slice(*SSN_FIELDS).compact.present?

      if params.legal_first_name.present?
        user.profile.update(legal_first_name: params.legal_first_name)
      end

      if params.dec_2021_attestation_at.present?
        user.profile.update(
          dec_2021_attestation_at: params.dec_2021_attestation_at
        )
      end

      if params.rdc_jan_2022_attestation_at.present?
        user.profile.update(
          rdc_jan_2022_attestation_at: params.rdc_jan_2022_attestation_at
        )
      end

      if params.june_2022_attested_at.present?
        user.profile.update(june_2022_attested_at: params.june_2022_attested_at)
      end
    end

    def valid_params?
      return @valid unless @valid.nil?

      validate_physical_address
      validate_mailing_address
      validate_date_of_birth
      validate_anniversary
      validate_legal_first_name

      @valid = errors.blank?
    end

    def copy_physical_address_to_mailing(force: false)
      if force || mailing_address_is_empty?
        MAILING_FIELDS.map do |field|
          user.profile[field] =
            user.profile.send(field.to_s.gsub('mailing_', '').to_sym)
        end
      end
      user.profile.save
    end

    private

    def validate_date_of_birth
      return unless params.date_of_birth.present?

      date = Date.parse(params.date_of_birth)
      if date.before?(122.years.ago)
        errors << {
          date_of_birth:
            'Did you know? The oldest known person on record lived 122 years.'
        }
      end

      if date.after?(Date.current)
        errors << {
          date_of_birth:
            "Your birth date cannot be in the future (we don't yet support time travelers)."
        }
      elsif date.after?(18.years.ago)
        # TODO: Need to account for companions/minors later on.
        errors << {
          date_of_birth: 'You need to be 18 years or older to open an account.'
        }
      end
    rescue Date::Error
      errors << { date_of_birth: 'Your date of birth must be a valid date.' }
    end

    def validate_anniversary
      return unless params.anniversary.present?

      date = Date.parse(params.anniversary)
    rescue Date::Error
      errors << { anniversary: 'Your anniversary must be a valid date.' }
    end

    def validate_legal_first_name
      return if params.legal_first_name.blank?

      name_validator = Users::NameValidator.new(params.legal_first_name)

      if name_validator.invalid?
        errors << {
          legal_first_name:
            "Sorry, your legal first name #{name_validator.error_message}."
        }
      end
    end

    def validate_physical_address
      return unless updated_physical_address_is_present?

      street_1_validator =
        ::Address::NameValidator.new(physical_address.street_line_1)
      unless street_1_validator.valid?
        errors << {
          street_address_1:
            "Your street address #{street_1_validator.error_message}."
        }
      end

      street_2_validator =
        ::Address::NameValidator.new(physical_address.street_line_2)
      if physical_address.street_line_2.present? && !street_2_validator.valid?
        errors << {
          street_address_2:
            "Your street address #{street_2_validator.error_message}."
        }
      end

      city_validator =
        ::Address::NameValidator.new(physical_address.city, type: :city)
      unless city_validator.valid?
        errors << { city: "Your city name #{city_validator.error_message}." }
      end

      state_validator =
        ::Address::NameValidator.new(physical_address.state, type: :state)
      unless state_validator.valid?
        errors << {
          state: "Your state abbreviation #{state_validator.error_message}."
        }
      end

      zip_validator =
        ::Address::NameValidator.new(
          physical_address.postal_code,
          type: :zipcode
        )
      unless zip_validator.valid?
        errors << { zipcode: "Your zip code #{zip_validator.error_message}." }
      end

      if errors.blank? && !skip_address_verify && !physical_address.valid?
        errors << {
          street_address_1: 'Your residential address could not be verified.'
        }
      end
    end

    def validate_mailing_address
      return unless updated_mailing_address_is_present?

      street_1_validator =
        ::Address::NameValidator.new(mailing_address.street_line_1)
      unless street_1_validator.valid?
        errors << {
          mailing_street_address_1:
            "Your mailing street address #{street_1_validator.error_message}."
        }
      end

      street_2_validator =
        ::Address::NameValidator.new(mailing_address.street_line_2)
      if mailing_address.street_line_2.present? && !street_2_validator.valid?
        errors << {
          mailing_street_address_2:
            "Your mailing street address #{street_2_validator.error_message}."
        }
      end

      city_validator =
        ::Address::NameValidator.new(mailing_address.city, type: :city)
      unless city_validator.valid?
        errors << {
          mailing_city:
            "Your mailing city name #{city_validator.error_message}."
        }
      end

      state_validator =
        ::Address::NameValidator.new(mailing_address.state, type: :state)
      unless state_validator.valid?
        errors << {
          mailing_state:
            "Your mailing state abbreviation #{state_validator.error_message}."
        }
      end

      zip_validator =
        ::Address::NameValidator.new(
          mailing_address.postal_code,
          type: :zipcode
        )
      unless zip_validator.valid?
        errors << {
          mailing_zipcode:
            "Your mailing zip code #{zip_validator.error_message}."
        }
      end

      if errors.blank? && !skip_address_verify && !mailing_address.valid?
        errors << {
          mailing_street_address_1:
            'Your mailing address could not be verified.'
        }
      end
    end

    def update_address_fields
      handle_physical_address_updates
      handle_mailing_address_updates

      # dont do this yet - we will when we expose mailing for partner in onboarding
      # copy_physical_address_to_mailing
      user.profile.save
    end

    def handle_physical_address_updates
      return unless updated_physical_address_is_present?

      user.profile.street_address_1 = physical_address.street_line_1
      user.profile.street_address_2 = physical_address.street_line_2.presence
      user.profile.city = physical_address.city
      user.profile.state = physical_address.state
      user.profile.zipcode = physical_address.postal_code
    end

    def handle_mailing_address_updates
      return unless updated_mailing_address_is_present?

      user.profile.mailing_street_address_1 = mailing_address.street_line_1
      user.profile.mailing_street_address_2 =
        mailing_address.street_line_2.presence
      user.profile.mailing_city = mailing_address.city
      user.profile.mailing_state = mailing_address.state
      user.profile.mailing_zipcode = mailing_address.postal_code
    end

    def mailing_address_is_empty?
      MAILING_FIELDS.select { |field| user.profile.send(field).present? }.empty?
    end

    def updated_mailing_address_is_present?
      MAILING_FIELDS.select { |field| params.send(field).present? }.present?
    end

    def updated_physical_address_is_present?
      PHYSICAL_FIELDS.select { |field| params.send(field).present? }.present?
    end

    def physical_address
      return nil unless updated_physical_address_is_present?
      @physical_address ||=
        Address::Domestic.new(
          street_line_1: params.street_address_1.presence&.strip,
          street_line_2: params.street_address_2.presence&.strip,
          city: params.city.presence&.strip,
          state: params.state.presence&.strip,
          postal_code: params.zipcode.presence&.strip
        )
    end

    def mailing_address
      return nil unless updated_mailing_address_is_present?
      @mailing_address ||=
        Address::Domestic.new(
          street_line_1: params.mailing_street_address_1.presence&.strip,
          street_line_2: params.mailing_street_address_2.presence&.strip,
          city: params.mailing_city.presence&.strip,
          state: params.mailing_state.presence&.strip,
          postal_code: params.mailing_zipcode.presence&.strip
        )
    end

    def update_ssn_fields
      if params.ssn_token.present?
        user.profile.update(
          ssn_token: params.ssn_token,
          ssn_last_4: params.ssn_last_4
        )
      else
        hash_params = params.to_h
        ErrorLog.create(
          location: "#{self.class}#update_ssn_fields",
          message: 'SSN information is incomplete.',
          data: {
            provided_keys: {
              ssn: hash_params.has_key?(:ssn),
              ssn_last_4: hash_params.has_key?(:ssn_last_4),
              ssn_token: hash_params.has_key?(:ssn_token)
            }
          },
          source: user.profile
        )
      end
    end
  end
end

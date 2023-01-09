module Users
  class ProfileUpdater
    CITY_STATE_VALIDATE_REGEX = /[^^A-Za-z\s\&,-]/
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

      if updated_physical_address_is_present?
        if !physical_address.usable?
          errors << {
            street_address_1: 'Your residential address is not valid.'
          }
        elsif !skip_address_verify && !physical_address.valid?
          errors << {
            street_address_1: 'Your residential address could not be verified.'
          }
        end
      end

      if updated_mailing_address_is_present?
        if !mailing_address.usable?
          errors << { street_address_1: 'Your mailing address is not valid.' }
        elsif !skip_address_verify && !mailing_address.valid?
          errors << {
            street_address_1: 'Your  mailing address could not be verified.'
          }
        end
      end
      @valid = errors.blank?
    end

    private

    def update_address_fields
      handle_physical_address_updates
      handle_mailing_address_updates

      # dont do this yet - we will when we expose mailing for partner in onboarding
      # copy_physical_address_to_mailing
      user.profile.save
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

    def handle_physical_address_updates
      return unless updated_physical_address_is_present?

      user.profile.street_address_1 = physical_address.street_line_1
      user.profile.street_address_2 = physical_address.street_line_2.presence
      user.profile.city = params.city
      user.profile.state = params.state
      user.profile.zipcode = params.zipcode
    end

    def handle_mailing_address_updates
      return unless updated_mailing_address_is_present?

      if params.mailing_street_address_1.present? ||
           params.mailing_street_address1.present?
        street =
          params.mailing_street_address_1 || params.mailing_street_address1
        user.profile.mailing_street_address_1 = street
      end

      # check for nil b/c street2 can be blank
      if params.mailing_street_address_2 != nil ||
           params.mailing_street_address2 != nil
        street =
          params.mailing_street_address_2 || params.mailing_street_address2
        user.profile.mailing_street_address_2 = street
      end

      if params.mailing_city.present? &&
           params.mailing_city.gsub(CITY_STATE_VALIDATE_REGEX, '') ==
             params.mailing_city
        user.profile.mailing_city = params.mailing_city
      end

      if params.mailing_state.present? &&
           params.mailing_state.gsub(CITY_STATE_VALIDATE_REGEX, '') ==
             params.mailing_state
        user.profile.mailing_state = params.mailing_state
      end
      if params.mailing_zipcode.present?
        user.profile.mailing_zipcode = params.mailing_zipcode
      end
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
          street_line_1:
            (
              params.street_address_1.presence ||
                params.street_address1.presence
            )&.strip,
          street_line_2:
            (
              params.street_address_2.presence ||
                params.street_address2.presence
            )&.strip,
          city: params.city.presence&.strip,
          state: params.state.presence&.strip,
          postal_code: params.zipcode.presence&.strip
        )
    end

    def mailing_address
      return nil unless updated_mailing_address_is_present?
      @physical_address ||=
        Address::Domestic.new(
          street_line_1:
            (
              params.mailing_street_address_1.presence ||
                params.mailing_street_address1.presence
            )&.strip,
          street_line_2:
            (
              params.mailing_street_address_2.presence ||
                params.mailing_street_address2.presence
            )&.strip,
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
      elsif params.ssn.present?
        user.profile.update(ssn: params.ssn, ssn_last_4: params.ssn.last(4))
      else
        ErrorLog.create(
          location: "#{self.class}#update_ssn_fields",
          message: 'SSN information is incomplete.',
          data: {
            provided_keys:
              params
                .each_pair
                .each_with_object({}) { |(k, v), m| m[k] = v.present? }
          },
          source: user.profile
        )
      end
    end
  end
end

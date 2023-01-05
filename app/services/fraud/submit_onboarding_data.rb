module Fraud
  class SubmitOnboardingData
    attr_reader :user
    def initialize(user:)
      @user = user
    end

    def process
      return true # disabled 1/5/2023
      if user.profile.ssn_token.blank?
        ErrorLog.create(
          location: "#{self.class}#process",
          source: user,
          message: 'Cannot submit data to fraud provider without an SSN token',
          data: {
            user_id: user.id
          }
        )
        return false
      end

      response = customer_api.submit_onboarding_info(params: params)&.data
      user.update(fraud_synced_at: Time.current) if response.status == 'Success'

      RiskDatum.create(source: user, result: response.to_h, system: 'sardine')
    end

    private

    def customer_api
      Vault::Client.new(context: nil).sardine_customer_api
    end

    def params
      address = user.profile.address
      mailing_address = user.profile.mailing_address
      {
        session_key: user.universal_id, # 👾
        created_at: user.created_at,
        user_id: user.id,
        tin: user.profile.ssn_token,
        first_name: user.profile.legal_first_name || user.first_name,
        last_name: user.last_name,
        date_of_birth: user.profile.date_of_birth,
        street1: address.street_line_1,
        street2: address.street_line_2,
        city: address.city,
        state_abbrev: address.state,
        zipcode: address.postal_code,
        email_verified?: false,
        email: user.email,
        phone_number: "+1#{user.phone_number.gsub(/\D+/i, '')}",
        phone_verified?: false,
        mailing_street1: mailing_address.street_line_1,
        mailing_street2: mailing_address.street_line_2,
        mailing_city: mailing_address.city,
        mailing_state_abbrev: mailing_address.state,
        mailing_zipcode: mailing_address.postal_code
      }
    end
  end
end

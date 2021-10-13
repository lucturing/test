module Fraud
  class SubmitOnboardingData
    attr_reader :user
    def initialize(user:)
      @user = user
    end

    def process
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
      {
        session_key: user.universal_id, # 👾
        created_at: user.created_at,
        user_id: user.id,
        tin: user.profile.ssn_token,
        first_name: user.profile.legal_first_name || user.first_name,
        last_name: user.last_name,
        date_of_birth: user.profile.date_of_birth,
        street1: user.profile.street_address_1,
        street2: user.profile.street_address_2,
        city: user.profile.city,
        state_abbrev: user.profile.state,
        zipcode: user.profile.zipcode,
        email_verified?: false,
        email: user.email,
        phone_number: "+1#{user.phone_number.gsub(/\D+/i, '')}",
        phone_verified?: false
      }
    end
  end
end

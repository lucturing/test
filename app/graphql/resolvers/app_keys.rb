module Resolvers
  class AppKeys < BaseResolver
    argument :zeta_app_key, String, required: true
    type Types::AppKeysType, null: true

    def resolve(zeta_app_key:)
      if AppKey.valid?(zeta_app_key)
        OpenStruct.new(
          id: SecureRandom.hex,
          moneypass: ENV.fetch('MONEYPASS_KEY'),
          plaid_public_key: ENV.fetch('PLAID_PUBLIC_KEY'),
          plaid_callback_url: ENV.fetch('PLAID_CALLBACK_URL'),
          plaid_env: ENV.fetch('PLAID_ENV'),
          google_maps_key: ENV.fetch('GOOGLE_MAPS_KEY')
        )
      else
        OpenStruct.new(
          id: SecureRandom.hex,
          moneypass: '',
          plaid_public_key: '',
          plaid_callback_url: '',
          plaid_env: '',
          google_maps_key: ''
        )
      end
    end
  end
end

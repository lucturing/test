module Resolvers
  class AppKeys < BaseResolver
    argument :zeta_app_key, String, required: true
    type Types::AppKeysType, null: true

    def resolve(zeta_app_key:)
      if AppKey.valid?(zeta_app_key)
        OpenStruct.new(
          id: SecureRandom.hex,
          moneypass: ENV.fetch('MONEYPASS_KEY'),
          google_maps_key: ENV.fetch('GOOGLE_MAPS_KEY'),
          token_id_key: ENV.fetch('TOKEN_ID_KEY')
        )
      else
        OpenStruct.new(id: SecureRandom.hex, moneypass: '', google_maps_key: '')
      end
    end
  end
end

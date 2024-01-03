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
          global_waitlist_on: waitlist_enabled,
          token_id_key: ENV.fetch('TOKEN_ID_KEY'),
          platform_status_message:
            SystemFeature.get(feature: 'platform_status_message')&.value,
          platform_status_level:
            SystemFeature.get(feature: 'platform_status_level')&.value,
          april_enabled:
            if current_user&.team_member?
              true
            else
              ENV.fetch('APRIL_ENABLED', 'false') == 'true'
            end
        )
      else
        OpenStruct.new(
          id: SecureRandom.hex,
          moneypass: '',
          google_maps_key: '',
          global_waitlist_on: true,
          token_id_key: '',
          platform_status_message: '',
          platform_status_level: '',
          april_enabled: false
        )
      end
    end
  end
end

module Resolvers
  class AppKeys < BaseResolver
    argument :zeta_app_key, String, required: true
    type Types::AppKeysType, null: true

    def resolve(zeta_app_key:)
      end_time = Time.parse('2024-04-17 2:00:00 EDT')
      status_message =
        if Time.current.before?(end_time)
          'Scheduled maintenance 7-11 PM PST 4/16/24. Card controls, transactions, and balance updates may be impacted.'
        else
          SystemFeature.get(feature: 'platform_status_message')&.value
        end

      if AppKey.valid?(zeta_app_key)
        OpenStruct.new(
          id: SecureRandom.hex,
          moneypass: ENV.fetch('MONEYPASS_KEY'),
          google_maps_key: ENV.fetch('GOOGLE_MAPS_KEY'),
          global_waitlist_on: waitlist_enabled,
          token_id_key: ENV.fetch('TOKEN_ID_KEY'),
          platform_status_message: status_message,
          platform_status_level:
            SystemFeature.get(feature: 'platform_status_level')&.value,
          april_enabled: ENV.fetch('APRIL_ENABLED', 'false') == 'true',
          astra_deposit_minimum_in_cents:
            ENV.fetch('ASTRA_DEPOSIT_MINIMUM', 35_00),
          astra_withdrawal_minimum_in_cents:
            ENV.fetch('ASTRA_WITHDRAWAL_MINIMUM', 35_00)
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
          april_enabled: false,
          astra_deposit_minimum_in_cents: 0,
          astra_withdrawal_minimum_in_cents: 0
        )
      end
    end
  end
end

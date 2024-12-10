module Types
  class AppKeysType < BaseObject
    description 'Keys for clients'

    field :id, ID, null: true, description: 'A random ID for Apollo'
    field :moneypass, String, null: true, description: 'Moneypass API key'
    field :global_waitlist_on,
          Boolean,
          null: true,
          description: 'If the global waitlist is turned on'
    field :token_id_key, String, null: true, description: 'TokenID API key'
    field :google_maps_key,
          String,
          null: true,
          description: 'Google Maps API key'
    field :platform_status_message,
          String,
          null: true,
          description: 'Any status messages from the platform'
    field :platform_status_level,
          String,
          null: true,
          description: 'The severity of the status messages from the platform'
    field :april_enabled,
          Boolean,
          null: true,
          description: 'If April experience is enabled'
    field :april_top_card,
          String,
          null: true,
          description: 'The April UI experience config'
    field :astra_deposit_minimum_in_cents,
          Integer,
          null: true,
          description: 'The minimum amount for an Astra deposit transfer'
    field :astra_withdrawal_minimum_in_cents,
          Integer,
          null: true,
          description: 'The minimum amount for an Astra withdrawal transfer'
  end
end

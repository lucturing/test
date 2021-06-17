module Types
  class AppKeysType < BaseObject
    description 'Keys for clients'

    field :id, ID, null: true, description: 'A random ID for Apollo'
    field :moneypass, String, null: true, description: 'Moneypass API key'
    field :global_waitlist_on,
          Boolean,
          null: true, description: 'If the global waitlist is turned on'
    field :token_id_key, String, null: true, description: 'TokenID API key'
    field :google_maps_key,
          String,
          null: true, description: 'Google Maps API key'
  end
end

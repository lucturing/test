module Types
  class DigitalWalletTokenType < BaseObject
    description 'A digital wallet token for a card'

    field :id, ID, null: true
    field :status, String, null: true
    field :device_name, String, null: true
    field :service, String, null: true
  end
end

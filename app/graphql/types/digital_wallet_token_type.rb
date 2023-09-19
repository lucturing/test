module Types
  class DigitalWalletTokenType < BaseObject
    description 'A digital wallet token for a card'

    field :api_response, GraphQL::Types::JSON, null: true
    field :card_id, ID, null: true
    field :device_id, String, null: true
    field :device_location, String, null: true
    field :device_name, String, null: true
    field :device_type, String, null: true
    field :external_created_at, String, null: true
    field :external_updated_at, String, null: true
    field :fulfillment, GraphQL::Types::JSON, null: true
    field :id, ID, null: true
    field :network, String, null: true
    field :pan_reference_id, String, null: true
    field :service, String, null: true
    field :status, String, null: true
    field :token_pan_last4, String, null: true
    field :token_reference_id, String, null: true
    field :token_requestor_id, String, null: true
    field :token_requestor_name, String, null: true
  end
end

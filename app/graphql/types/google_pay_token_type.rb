module Types
  class GooglePayTokenType < BaseObject
    description 'Response object for Google Pay provisioning'

    field :display_name, String, null: true, description: 'The name of the card'
    field :last_digits,
          String,
          null: true,
          description: 'The last digits of the card'
    field :network, String, null: true, description: 'The card network'
    field :token_service_provider,
          String,
          null: true,
          description: 'The provider who issued the token'
    field :opaque_payment_card,
          String,
          null: true,
          description: 'The tokenized card'
    field :user_address,
          Types::AddressType,
          null: true,
          description: 'The user address on file for the card'
  end
end

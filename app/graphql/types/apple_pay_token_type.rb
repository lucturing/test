module Types
  class ApplePayTokenType < BaseObject
    description 'Response object for ApplePay provisioning'

    field :card_id,
          String,
          null: true,
          description: 'The ID of the card at the source institution'
    field :encrypted_pass_data,
          String,
          null: true,
          description: 'Encrypted data token'
    field :activation_data,
          String,
          null: true,
          description: 'Tokenized activation_data'
    field :ephemeral_public_key,
          String,
          null: true,
          description: 'A short-lived public key'
  end
end

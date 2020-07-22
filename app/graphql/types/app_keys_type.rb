module Types
  class AppKeysType < BaseObject
    description 'Keys for clients'

    field :id,
          ID,
          null: true,
          description:
            'A random ID for Apollo'
    field :moneypass,
          String,
          null: true,
          description:
            'Moneypass API key'
    field :plaid_public_key,
          String,
          null: true,
          description: 'Plaid Link Public key'
    field :plaid_callback_url,
          String,
          null: true,
          description: 'Plaid Link callback url'
    field :plaid_env,
          String,
          null: true,
          description:
            'Plaid link environment'
  end
end

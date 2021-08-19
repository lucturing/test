module Types
  class CardType < BaseObject
    description 'A debit card record'

    field :id, ID, null: true
    field :account, Types::AccountType, null: true
    field :activated_at, GraphQL::Types::ISO8601Date, null: true
    field :bank_client, String, null: true
    field :card_product_id, ID, null: true
    field :color, String, null: true
    field :created_at, GraphQL::Types::ISO8601Date, null: true
    field :estimated_arrives_on, GraphQL::Types::ISO8601Date, null: true
    field :last_four, String, null: true
    field :pin_is_set, Boolean, null: true
    field :status, String, null: true
    field :terminated_at, GraphQL::Types::ISO8601Date, null: true
    field :termination_reason, String, null: true
    field :user, Types::UserType, null: true
  end
end

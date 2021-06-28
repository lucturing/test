module Types
  class LedgerItemType < BaseObject
    description 'A ledger item record'
    implements Types::Interface::Model

    field :id, ID, null: true
    field :credit_amount_in_cents, Integer, null: true
    field :debit_amount_in_cents, Integer, null: true
    field :ending_balance_in_cents, Integer, null: true

    field :subaccount_id, ID, null: true
    field :source_type, String, null: true
    field :source_id, ID, null: true
    field :source, Types::Union::LedgerItemSourceType, null: true

    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
  end
end

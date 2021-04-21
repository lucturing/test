module Types
  class AdminRecurringTransferType < BaseObject
    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :from_type, String, null: true
    field :from, Types::Union::TransferrableSource, null: true
    field :to, Types::Union::TransferrableSource, null: true
    field :to_type, String, null: true

    field :frequency, String, null: true

    field :creator_id, ID, null: true
    field :creator, Types::UserType, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true

    field :disbursements, [Types::DisbursementType], null: true
    field :next_transfer, Types::TransferType, null: true

    field :deleted_at, GraphQL::Types::ISO8601DateTime, null: true

    field :day_one, Integer, null: true
    field :day_two, Integer, null: true
    field :month_one, Integer, null: true
    field :month_two, Integer, null: true
    field :starts_at, GraphQL::Types::ISO8601DateTime, null: true

    field :transfers, [Types::TransferType], null: true

    field :deleted_by_id, ID, null: true
  end
end

module Types
  class ReferralType < BaseObject
    field :id, ID, null: true
    field :status, String, null: true, method: :referrer_status
    field :referred_name, String, null: true
    field :referred_payout_in_cents, Integer, null: true
    field :referrer_payout_in_cents, Integer, null: true
    field :payout_cancellation_reason, String, null: true
    field :created_at, GraphQL::Types::ISO8601Date, null: true
    field :transaction,
          Types::TransactionType,
          null: true,
          method: :referrer_payout_transaction
  end
end

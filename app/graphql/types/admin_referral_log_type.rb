module Types
  class AdminReferralLogType < BaseObject
    field :id, ID, null: true
    field :converted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :converted_full_at, GraphQL::Types::ISO8601DateTime, null: true
    field :expired_at, GraphQL::Types::ISO8601DateTime, null: true
    field :expired_reason, String, null: true

    field :flag_level, String, null: true
    field :flagged_at, GraphQL::Types::ISO8601DateTime, null: true
    field :invalidated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :invalidated_reason, String, null: true
    field :ip_address, String, null: true

    field :os, String, null: true
    field :payout_canceled_at, GraphQL::Types::ISO8601DateTime, null: true
    field :payout_cancellation_reason, String, null: true
    field :previously_flagged_at, GraphQL::Types::ISO8601DateTime, null: true
    field :process_on, GraphQL::Types::ISO8601Date, null: true
    field :processed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :token, String, null: true
    field :user_agent, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true

    field :referral_link_id, ID, null: true
    field :referred_account_id, ID, null: true
    field :referred_payout_transaction_id, ID, null: true
    field :referred_user_id, ID, null: true
    field :referrer_payout_transaction_id, ID, null: true
  end
end

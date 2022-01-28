module Types
  class AdminReferralOfferType < BaseObject
    field :id, ID, null: true
    field :conversion_trigger, String, null: true
    field :day_limit_from_conversion_to_payout, Integer, null: true
    field :day_limit_from_impression_to_conversion_trigger, Integer, null: true
    field :fraud_risk, String, null: true
    field :max_referrer_payout_in_cents, Integer, null: true
    field :name, String, null: true
    field :payout_trigger, String, null: true
    field :referred_payout_in_cents, Integer, null: true
    field :referrer_payout_in_cents, Integer, null: true
    field :created_at, Types::GraphQL::ISO8601DateTime, null: true
    field :updated_at, Types::GraphQL::ISO8601DateTime, null: true
  end
end

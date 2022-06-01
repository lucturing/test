module Types
  class RevenueDataType < Types::BaseObject
    field :id, ID, null: true
    field :gross_interchange_in_cents, Integer, null: true
    field :interest_in_cents, Integer, null: true
    field :net_interchange_in_cents, Integer, null: true
    field :offers_affiliate_revenue_in_cents, Integer, null: true
    field :offers_conversion_count, Integer, null: true
    field :offers_payout_price_in_cents, Integer, null: true
    field :paid_ad_spend_in_cents, Integer, null: true
    field :processing_volume_in_cents, Integer, null: true
    field :reporting_month, GraphQL::Types::ISO8601Date, null: true
    field :zeta_interchange_in_cents, Integer, null: true
  end
end

module Types
  class SubscriptionInvoiceType < BaseObject
    description 'An invoice for a subscription'

    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :billing_cancelation_reason, String, null: true
    field :billing_canceled_at, GraphQL::Types::ISO8601DateTime, null: true
    field :billing_completed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :date_of_billing, GraphQL::Types::ISO8601Date, null: true
    field :refund_reason, String, null: true
    field :refunded_at, GraphQL::Types::ISO8601DateTime, null: true
    field :status, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :account_id, ID, null: true
    field :refunder_id, ID, null: true
    field :subscription_id, ID, null: true
  end
end

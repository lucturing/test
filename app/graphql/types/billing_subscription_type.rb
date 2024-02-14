module Types
  class BillingSubscriptionType < BaseObject
    description 'A subscription'

    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :canceled_at, GraphQL::Types::ISO8601DateTime, null: true
    field :deactivate_features_on, GraphQL::Types::ISO8601Date, null: true
    field :first_billing_date, GraphQL::Types::ISO8601Date, null: true
    field :status, String, null: true
    field :billing_account, Types::AccountType, null: true
    field :subscription_plan, Types::SubscriptionPlanType, null: true
    field :subscription_invoices, [Types::SubscriptionInvoiceType], null: true
    field :has_paid, Boolean, null: true
    def has_paid
      nil
    end
  end
end

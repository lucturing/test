module Types
  class SubscriptionPlanType < BaseObject
    description 'A subscription plan'

    field :id, ID, null: true
    field :account_limit, Integer, null: true
    field :member_limit, Integer, null: true
    field :active, Boolean, null: true
    field :amount_in_cents, Integer, null: true
    field :billing_start_date, GraphQL::Types::ISO8601Date, null: true
    def billing_start_date
      @object.calc_billing_start_date(Date.current)
    end
    field :code, String, null: true
    field :discount_perc, Integer, null: true
    def discount_perc
      @object.yearly? ? 30 : 0
    end
    field :eligible_team_types, [String], null: true
    field :name, String, null: true
    field :free_trial_quantity, Integer, null: true
    field :free_trial_type, String, null: true
    field :frequency, String, null: true
    field :team_limit, Integer, null: true
  end
end

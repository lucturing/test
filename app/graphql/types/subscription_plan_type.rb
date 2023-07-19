module Types
  class SubscriptionPlanType < BaseObject
    description 'A subscription plan'

    field :id, ID, null: true
    field :active, Boolean, null: true
    field :amount_in_cents, Integer, null: true
    field :code, String, null: true
    field :eligible_team_types, [String], null: true
    field :name, String, null: true
    field :free_trial_quantity, Integer, null: true
    field :free_trial_type, String, null: true
    field :frequency, String, null: true
    field :team_limit, Integer, null: true
  end
end

module Types
  class HouseholdType < BaseObject
    field :id, ID, null: true
    field :subscriptions, [Types::BillingSubscriptionType], null: true
    field :teams, [Types::AdminTeamType], null: true
    field :eligible_subscription_plans,
          [Types::SubscriptionPlanType],
          null: true
  end
end

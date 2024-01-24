module Types
  class HouseholdType < BaseObject
    field :id, ID, null: true
    field :subscriptions, [Types::BillingSubscriptionType], null: true
    field :teams,
          [Types::HouseholdTeamType],
          null: true,
          description: 'All teams in the household with limited data'
    field :usable_teams,
          [Types::TeamType],
          null: true,
          description:
            'All the teams in the household this user can interact with'
    def usable_teams
      @object.usable_teams(user: current_user)
    end
    field :members,
          [Types::HouseholdMemberType],
          null: true,
          description: 'All members of the household with limited data'
    def members
      context[:household_id] = object.id
      object.members
    end
    field :managers,
          [Types::HouseholdMemberType],
          null: true,
          description: 'Household managers, exposing limited data.'
    field :eligible_subscription_plans,
          [Types::SubscriptionPlanType],
          null: true,
          description: 'Subscription plans available to the household'
  end
end

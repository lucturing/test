module Types
  class HouseholdType < BaseObject
    field :id, ID, null: true
    field :name,
          String,
          null: true,
          description: 'The user-facing name of the household'
    field :max_member_count,
          Integer,
          null: true,
          description: 'The max number of members allowed in the household'
    field :remaining_member_slots,
          Integer,
          null: true,
          description:
            'The number of remaining members that can be added to the household'
    def remaining_member_slots
      0
    end

    field :subscriptions, [Types::BillingSubscriptionType], null: true
    field :teams,
          [Types::HouseholdTeamType],
          null: true,
          description: 'All teams in the household with limited data'
    def teams
      if object.managed_by?(user: current_user)
        object.teams.active.with_open_accounts
      elsif object.includes_member?(user: current_user)
        object.usable_teams(user: current_user).active.with_open_accounts
      else
        ::Team.none
      end
    end
    field :usable_teams,
          [Types::TeamType],
          null: true,
          description:
            'All the teams in the household this user can interact with'
    def usable_teams
      object.usable_teams(user: current_user).active.with_open_accounts
    end
    field :members,
          [Types::HouseholdMemberType],
          null: true,
          description: 'All members of the household with limited data'
    def members
      # Makes the household ID available to the member type as context[:household_id]!
      # https://graphql-ruby.org/queries/executing_queries#scoped-context
      context.scoped_set!(:household_id, object.id)
      if object.managed_by?(user: current_user)
        object.members
      else
        object
          .team_members
          .joins(:teams)
          .where(teams: { id: current_user.team_ids })
          .distinct
      end
    end
    field :managers,
          [Types::HouseholdMemberType],
          null: true,
          description: 'Household managers, exposing limited data.'
    field :eligible_subscription_plans,
          [Types::SubscriptionPlanType],
          null: true,
          description: 'Subscription plans available to the household'
    field :instant_subscription_plans,
          [Types::SubscriptionPlanType],
          null: true,
          description:
            'Subscription plans available to the household that will bill immediately'
    def instant_subscription_plans
      []
    end
    field :pending_invitations, [Types::InvitationType], null: true
    def pending_invitations
      []
    end
  end
end

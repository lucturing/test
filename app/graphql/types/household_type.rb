module Types
  class HouseholdType < BaseObject
    field :id, ID, null: true
    field :name,
          String,
          null: true,
          description: 'The user-facing name of the household'
    field :free_trial_max_member_count,
          Integer,
          null: true,
          description:
            'The max number of members allowed in the household during a free trial without upgrading'
    def free_trial_max_member_count
      ::Household::DEFAULT_UNSUBSCRIBED_MAX_MEMBERS
    end
    field :max_member_count,
          Integer,
          null: true,
          description: 'The max number of members allowed in the household'
    field :global_max_member_limit,
          Integer,
          null: true,
          description:
            'The absolute max number of members allowed in the household if subscribed'
    field :remaining_member_slots,
          Integer,
          null: true,
          description:
            'The number of remaining members that can be added to the household'
    field :free_trial_max_account_count,
          Integer,
          null: true,
          description:
            'The max number of accounts allowed in the household during a free trial without upgrading'
    def free_trial_max_account_count
      ::Household::DEFAULT_UNSUBSCRIBED_MAX_ACCOUNTS
    end
    field :global_max_account_limit,
          Integer,
          null: true,
          description:
            'The absolute max number of accounts allowed in the household if subscribed'

    field :max_account_count,
          Integer,
          null: true,
          description: 'The max number of accounts allowed in the household'
    field :remaining_account_slots,
          Integer,
          null: true,
          description:
            'The number of remaining accounts that can be added to the household'

    field :subscriptions, [Types::BillingSubscriptionType], null: true
    field :teams,
          [Types::HouseholdTeamType],
          null: true,
          description: 'All teams in the household with limited data'
    def teams
      if object.managed_by?(user: current_user)
        object.teams.active
      elsif object.includes_member?(user: current_user)
        object.usable_teams(user: current_user).active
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
      object.usable_teams(user: current_user).active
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

    field :companions, [Types::CompanionType], null: true
    field :actual_account_count,
          Integer,
          null: true,
          description:
            'The full count of the active accounts in the household regardless of current user visibility'
    def actual_account_count
      object.accounts.open.count
    end

    field :actual_member_count,
          Integer,
          null: true,
          description:
            'The full count of the members and companions on the team regardless of current user visibility',
          method: :member_and_invitation_count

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
    field :pending_invitations, [Types::InvitationType], null: true
  end
end

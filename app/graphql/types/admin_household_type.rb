module Types
  class AdminHouseholdType < Types::HouseholdType
    field :additional_owner_invitations, [Types::InvitationType], null: true
    field :teams,
          [Types::AdminTeamType],
          null: true,
          description: 'All teams in the household with limited data'
    def teams
      object.teams
    end
    field :members,
          [Types::AdminUserType],
          null: true,
          description: 'All members of the household'
    def members
      object.members
    end
    field :managers,
          [Types::AdminUserType],
          null: true,
          description: 'Household managers'
    field :eligible_admin_subscription_plans,
          [Types::SubscriptionPlanType],
          null: true,
          description: 'Subscription plans available to the household via admin change'
    field :usable_teams,
          [Types::AdminTeamType],
          null: true,
          description:
            'All the teams in the household this user can interact with' do
      # Allow Jarvis to filter by user access level
      argument :user_id, ID, required: false
    end
    def usable_teams(user_id: nil)
      if user_id.present?
        user = User.find_by(id: user_id)
        @object.usable_teams(user:)
      elsif current_admin.present?
        @object.teams
      else
        ::Team.none
      end
    end
  end
end

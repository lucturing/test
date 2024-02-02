module Types
  # Limited info type for the Team model
  class HouseholdTeamType < BaseObject
    field :id, ID, null: true, description: 'unique identifier for the team'
    field :avatar,
          Types::AssetType,
          null: true,
          description: 'profile avatar image for the team'
    def avatar
      object.avatar if object.member_ids&.include? current_user.id
    end
    field :name, String, null: true, description: 'name of the team'
    def name
      if object.member_ids&.include? current_user.id
        object.name
      else
        'Member account'
      end
    end
    field :accounts,
          [Types::HouseholdAccountType],
          null: true,
          description: 'accounts on the team'
    def accounts
      if object.member_ids&.include? current_user.id
        object.accounts
      else
        Account.none
      end
    end

    field :is_vip, Boolean, null: true
    def is_vip
      object.accounts.vip.exists?
    end

    field :members, [Types::HouseholdMemberType], null: true
    def members
      context.scoped_set!(
        :current_account,
        object.accounts.open.order(:created_at).first
      )
      if object.member_ids&.include? current_user.id
        object.members
      else
        User.none
      end
    end
  end
end

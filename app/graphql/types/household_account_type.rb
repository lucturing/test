module Types
  # Limited info type for the Account model
  class HouseholdAccountType < BaseObject
    field :id, ID, null: true, description: 'unique identifier for the account'
    field :account_type,
          String,
          null: true,
          description: 'The type of account, e.g. individual vs joint'
    field :mask,
          String,
          null: true,
          description: 'last 4 digits of the account number'
    def mask
      if @object.user_ids.include?(current_user.id)
        @object.mask.to_s.rjust(4, '0')
      end
    end
    field :balances, Types::AccountBalancesType, null: true
    def balances
      @object.user_ids.include?(current_user.id) ? @object.balances : nil
    end
    field :is_vip,
          Boolean,
          null: true,
          description: 'Whether or not the account is on the VIP tier'
    def is_vip
      @object.is_vip? if @object.user_ids.include?(current_user.id)
    end

    field :owners,
          [Types::HouseholdMemberType],
          null: true,
          description: 'Account owners (limited info)'

    field :household_name,
          String,
          null: true,
          description: 'The name of the household this account is in'
    def household_name
      @object.household&.name
    end

    field :household_id,
          ID,
          null: true,
          description: 'The ID of the household this account is in'
    def household_id
      @object.household&.id
    end

    field :team_name,
          String,
          null: true,
          description: 'The name of the team this account is in'
    def team_name
      @object.team&.name
    end

    field :team_id,
          String,
          null: true,
          description: 'The ID of the team this account is in'
    def team_id
      @object.team&.id
    end
  end
end

module Types
  class TeamType < BaseObject
    field :id, ID, null: true
    field :accounts, [Types::AccountType], null: true
    def accounts
      if @object.member_ids.include?(current_user.id)
        @object.archived? ? @object.accounts : @object.accounts.open
      else
        Account.none
      end
    end
    field :avatar, Types::AssetType, null: true

    field :bank_client,
          Types::Enum::BankClientType,
          null: true,
          description:
            'DEPRECATED - The bank client backing the account(s) on this team'

    def bank_client
      @object.accounts.pluck(:bank_client).first
    end

    field :features, [String], null: true
    def features
      @object.enabled_features.map(&:name)
    end

    field :feature_limited, Boolean, null: true
    field :group_type, String, null: true
    field :household, Types::HouseholdType, null: true
    field :balance_preference, String, null: true
    def balance_preference
      @object.team_memberships.find_by(user: current_user)&.balance_preference
    end

    field :is_vip, Boolean, null: true
    def is_vip
      @object.accounts.vip.exists?
    end

    field :members, [Types::UserType], null: true
    def members
      context.scoped_set!(
        :current_account,
        object.accounts.open.order(:created_at).first
      )
      if (@object.member_ids || []).include?(current_user.id)
        @object.members
      else
        User.none
      end
    end
    field :companions, [Types::CompanionType], null: true
    def companions
      Companion.active.where(account_id: @object.accounts.pluck(:id))
    end

    field :name, String, null: true
    field :subscriptions, [Types::BillingSubscriptionType], null: true

    field :waitlists, [String], null: true
    def waitlists
      @object.waitlists.map(&:name)
    end
  end
end

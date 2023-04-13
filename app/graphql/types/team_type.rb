module Types
  class TeamType < BaseObject
    field :id, ID, null: true
    field :name, String, null: true
    field :feature_limited, Boolean, null: true
    field :members, [Types::UserType], null: true
    field :accounts, [Types::AccountType], null: true
    def accounts
      @object.archived? ? @object.accounts : @object.accounts.open
    end

    field :avatar, Types::AssetType, null: true
    field :group_type, String, null: true
    field :features, [String], null: true
    def features
      @object.enabled_features.map(&:name)
    end
    field :waitlists, [String], null: true
    def waitlists
      @object.waitlists.map(&:name)
    end

    field :is_vip, Boolean, null: true
    def is_vip
      @object.accounts.vip.exists?
    end

    # fbo migration
    field :bank_client,
          Types::Enum::BankClientType,
          null: true,
          description: 'The bank client backing the account(s) on this team'

    def bank_client
      @object.accounts.pluck(:bank_client).first
    end
  end
end

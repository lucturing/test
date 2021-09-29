module Types
  class AdminTeamType < BaseObject
    field :id, ID, null: true
    field :name, String, null: true
    field :feature_limited, Boolean, null: true
    field :members, [Types::AdminUserType], null: true
    field :accounts, [Types::AdminAccountType], null: true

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

module Types
  class AdminTeamType < BaseObject
    field :id, ID, null: true
    field :name, String, null: true
    field :feature_limited, Boolean, null: true
    field :members, [Types::AdminUserType], null: true
    field :accounts, [Types::AdminAccountType], null: true
  end
end

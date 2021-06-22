module Types
  class TeamType < BaseObject
    field :id, ID, null: true
    field :name, String, null: true
    field :feature_limited, Boolean, null: true
    field :members, [Types::UserType], null: true
    field :accounts, [Types::AccountType], null: true
  end
end

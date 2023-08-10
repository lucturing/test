module Types
  class AdminTeamType < BaseObject
    field :id, ID, null: true
    field :name, String, null: true
    field :feature_limited, Boolean, null: true
    field :members, [Types::AdminUserType], null: true
    field :accounts, [Types::AdminAccountType], null: true
    field :features, [String], null: true
    def features
      @object.enabled_features.map(&:name)
    end
    field :household, Types::HouseholdType, null: true
  end
end

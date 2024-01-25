module Types
  # Limited info type for the User model
  class HouseholdMemberType < BaseObject
    field :id, ID, null: true, description: 'unique identifier for the user'

    field :avatar,
          Types::AssetType,
          null: true,
          description: 'profile avatar image for the user'
    def avatar
      object&.profile&.avatar
    end
    field :email, String, null: true, description: 'email address for the user'
    field :first_name,
          String,
          null: true,
          description: 'first name for the user'
    field :last_name, String, null: true, description: 'last name for the user'
    field :name,
          String,
          null: true,
          description: 'full name for the user (first & last)'
    field :household_role,
          String,
          null: true,
          description:
            'Level of permissions the user has for this household - manager, member, etc. Null if not a member of the household' do
      argument :household_id, ID, required: false
    end
    def household_role(household_id: nil)
      # If queried as a child node of a household, use the household ID set in context via Types::HouseholdType#members
      # If we query for a single household member, we'll need to pass the household ID in as a variable
      if [context[:household_id].presence, household_id.presence].compact
           .length > 1
        raise GraphQL::ExecutionError,
              'Household lookup conflict - household_id set in context and passed as a variable'
      end
      if context[:household_id].presence || household_id.presence
        object
          .household_users
          .find_by(household_id: context[:household_id] || household_id)
          &.role
      else
        nil
      end
    end
  end
end

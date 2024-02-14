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
    field :phone_number,
          String,
          null: true,
          description: 'Phone number for the user'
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
            'Level of permissions the user has for this household - manager, member, etc. Null if not a member of the household'
    def household_role
      # If queried as a child node of a household, use the household ID set in context via Types::HouseholdType#members
      if context[:household_id].presence
        object
          .household_users
          .find_by(household_id: context[:household_id])
          &.role
      else
        nil
      end
    end
  end
end

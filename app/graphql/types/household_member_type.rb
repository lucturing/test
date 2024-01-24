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
      # If we add a query for a single household member, we'll need to pass the household ID in as a variable
      # TODO: Add a check for a mismatched household ID and raise an error if someone's trying to do something weird
      if context[:household_id] || household_id
        # Something like this (ENG-5919)
        # object.household_roles.find_by(household_id: context[:household_id] || household_id)&.role
        'manager'
      else
        nil
      end
    end
  end
end

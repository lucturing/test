module Types
  # Limited info type for the User model
  class HouseholdMemberType < BaseObject
    field :id, ID, null: true, description: 'unique identifier for the user'
    field :identity_id,
          ID,
          null: true,
          description: 'The global identifier for the user'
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
    field :avatar_color, String, null: true
    def avatar_color
      # In an ideal world, the user could pick their own color...
      if current_user&.id == @object.id
        Types::UserType::AVATAR_COLORS[:P1]
        # FOR FUTURE USE: psuedo code
        # elsif object_is_a_companion_for_this_account?
        #   Types::UserType::AVATAR_COLORS[:COMPANION]
      elsif context[:current_account].present?
        # get the order of the user in the account
        idx =
          context[:current_account]
            .account_ownerships
            .where.not(user_id: current_user.id)
            .order(:created_at)
            .pluck(:user_id)
            .index(@object.id)

        case idx
        when 0
          Types::UserType::AVATAR_COLORS[:P2]
        when 1
          Types::UserType::AVATAR_COLORS[:P3]
        when 2
          Types::UserType::AVATAR_COLORS[:P4]
        else
          Types::UserType::AVATAR_COLORS[:P2]
        end
      else
        nil
      end
    end
  end
end

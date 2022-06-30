module Resolvers
  class CurrentUser < BaseResolver
    type Types::UserType, null: true

    def resolve
      if current_user
        unless current_user.temp_email == current_user.email
          current_user.sync_temp_fields
        end
      end
      current_user
    end
  end
end

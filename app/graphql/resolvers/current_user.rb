module Resolvers
  class CurrentUser < BaseResolver
    type Types::UserType, null: true

    def resolve
      if current_user
        unless current_user.temp_email == current_user.email
          current_user.update(temp_email: current_user.email)
        end
      end
      current_user
    end
  end
end

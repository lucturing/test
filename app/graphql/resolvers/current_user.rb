module Resolvers
  class CurrentUser < BaseResolver
    type Types::UserType, null: true, null: true

    def resolve
      current_user
    end
  end
end
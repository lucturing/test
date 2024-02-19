module Resolvers
  class ZetaPayees < BaseResolver
    type [Types::ZetaPayeeType], null: true

    def resolve
      return User.none unless current_user

      ::ZetaPay::AccessiblePayees.new(user: current_user).all
    end
  end
end

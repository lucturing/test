module Resolvers
  class ZetaPayees < BaseResolver
    argument :id, ID, required: true

    type [Types::ZetaPayeeType], null: true

    def resolve
      return User.none unless current_user

      # zeta payees for user
    end
  end
end

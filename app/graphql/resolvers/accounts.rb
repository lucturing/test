module Resolvers
  class Accounts < BaseResolver
    type [Types::AccountType], null: true

    def resolve
      return Account.none unless current_user

      Account.where(user_id: [current_user.id, current_user.partner&.id].compact)
    end
  end
end
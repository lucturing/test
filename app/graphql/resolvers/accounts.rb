module Resolvers
  class Accounts < BaseResolver
    type [Types::AccountType], null: true

    def resolve
      return Account.none unless current_user

      current_user.accounts
    end
  end
end

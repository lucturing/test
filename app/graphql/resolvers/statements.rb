module Resolvers
  class Statements < BaseResolver
    argument :account_id, ID, required: false
    argument :scope, Types::Enum::StatementScope, required: false

    type [Types::StatementType], null: true

    def resolve(scope: 'all', account_id: nil)
      return ::Statement.none unless current_user
      accounts =
        if account_id
          current_user.accounts.where(id: account_id)
        else
          current_user.accounts
        end
      return ::Statement.none unless accounts.present?

      ::Statement.where(account: accounts).send(scope)
    end
  end
end

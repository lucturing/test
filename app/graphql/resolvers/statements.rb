module Resolvers
  class Statements < BaseResolver
    argument :account_id, ID, required: false
    argument :scope, Types::Enum::StatementScope, required: false

    type [Types::StatementType], null: true

    def resolve(scope: 'all', account_id: nil)
      return ::Statement.none unless current_user
      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.main_account
        end
      return ::Statement.none unless account

      Statement.where(account: account).send(scope)
    end
  end
end

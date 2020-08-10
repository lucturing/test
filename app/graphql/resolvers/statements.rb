module Resolvers
  class Statements < BaseResolver
    argument :scope, Types::Enum::StatementScope, required: false

    type [Types::StatementType], null: true

    def resolve(scope: 'all')
      return ::Statement.none unless current_user

      Statement.where(account_id: current_user.accounts.map(&:id)).send(scope)
    end
  end
end

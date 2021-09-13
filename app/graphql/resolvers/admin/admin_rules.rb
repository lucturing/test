module Resolvers
  module Admin
    class AdminRules < BaseResolver
      argument :account_id, ID, required: true

      type [Types::RuleType], null: true

      def resolve(account_id:)
        return Rule.none unless current_admin
        account = ::Account.find_by(id: account_id)

        return Rule.none unless account

        Rule.for_account(account)
      end
    end
  end
end

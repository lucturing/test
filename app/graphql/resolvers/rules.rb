module Resolvers
  class Rules < BaseResolver
    argument :account_id, ID, required: false

    type [Types::RuleType], null: true

    def resolve(account_id: nil)
      return Rule.none unless current_user

      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.main_account
        end

      Rule.for_account(account).active
    end
  end
end

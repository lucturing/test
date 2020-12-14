module Resolvers
  class ExternalAccounts < BaseResolver
    argument :filter, String, required: false

    type [Types::ExternalAccountType], null: true

    def resolve(argument: 'liabilities')
      return ExternalAccount.none unless current_user

      ExternalAccount.where(account_id: current_user.accounts.pluck(:id))
    end
  end
end

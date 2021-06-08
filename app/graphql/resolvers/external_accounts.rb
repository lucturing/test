module Resolvers
  class ExternalAccounts < BaseResolver
    argument :account_ids, [ID], required: false
    argument :filter, String, required: false

    type [Types::ExternalAccountType], null: true

    def resolve(argument: 'liabilities', account_ids: [])
      return ExternalAccount.none unless current_user

      user_account_ids = current_user.accounts.pluck(:id)
      account_ids_to_query =
        if account_ids.present?
          [account_ids].select { |id| id.to_i.in?(user_account_ids) }
        else
          user_account_ids
        end

      ExternalAccount.where(account_id: account_ids_to_query)
    end
  end
end

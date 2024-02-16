module Mutations
  class AddZetaAccountsToAstra < BaseMutation
    description "Used add a user's Zeta account to Astra for a user."

    argument :account_id, String, required: true

    field :accounts, Types::AccountType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(account_id: nil)
      unless current_user
        return(
          OpenStruct.new(
            accounts: nil,
            errors: service_errors([{ message: 'User must be signed in' }])
          )
        )
      end

      unless current_user.astra_access_token.present?
        return(
          OpenStruct.new(
            accounts: nil,
            errors:
              service_errors([{ message: 'User has not authorized Astra.' }])
          )
        )
      end

      accounts =
        if account_id
          current_user.accounts.open.where(id: account_id)
        else
          current_user.accounts.open
        end

      accounts.map do |account|
        creator =
          Astra::Accounts::Creator.new(user: current_user, account: account)
        creator.process
      end

      OpenStruct.new(accounts: accounts, errors: [])
    end
  end
end

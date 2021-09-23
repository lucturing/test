module Mutations
  class SendDirectDeposit < BaseMutation
    description 'Triggers the direct deposit email to the user'
    argument :account_id, ID, required: false

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: false

    def resolve(account_id: nil)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('currentUser', 'must be signed in')]
          )
        )
      end

      unless current_user.accounts.first
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('currentUser', 'has no accounts')]
          )
        )
      end

      account =
        current_user.accounts.find_by(id: account_id) ||
          current_user.accounts.first
      AccountMailer.direct_deposit(user: current_user, account: account).deliver
      OpenStruct.new(ok: true, errors: [])
    end
  end
end

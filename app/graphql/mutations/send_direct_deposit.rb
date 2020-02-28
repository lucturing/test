module Mutations
  class SendDirectDeposit < BaseMutation
    description "Triggers the direct deposit email to the user"

    field :errors, [Types::ErrorType] , null: true
    field :ok, Boolean, null: false

    def resolve
      return OpenStruct.new(
        ok: false,
        errors: [error_response('currentUser', 'must be signed in')]
      ) unless current_user

      return OpenStruct.new(
        ok: false,
        errors: [error_response('currentUser', 'has no accounts')]
      ) unless current_user.accounts.first

      AccountMailer.direct_deposit(
        user: current_user,
        account: current_user.accounts.first
      ).deliver
      OpenStruct.new( ok: true, errors: [] )
    end
  end
end

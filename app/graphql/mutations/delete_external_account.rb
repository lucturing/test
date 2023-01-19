module Mutations
  class DeleteExternalAccount < BaseMutation
    description 'Delete a external account'

    argument :id, ID, required: true

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      ea = current_user.external_accounts.find_by(id: id)

      unless ea
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end
      ExternalAccounts::Destroyer.new(external_account: ea, user: current_user)
        .process

      log_event(
        name: 'external-account-deleted',
        source: 'Mutations::DeleteExternalAccount',
        data: {
          id: ea.id
        }
      )

      OpenStruct.new(ok: true, errors: [])
    end
  end
end

module Mutations
  class DeleteCounterparty < BaseMutation
    description 'Delete a counterparty'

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

      cp = current_user.counterparties.visible.find_by(id: id)

      unless cp
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end
      Counterparties::Destroyer.new(counterparty: cp, user: current_user)
        .process

      log_event(
        name: 'counterparty-deleted',
        source: 'Mutations::DeleteCounterparty',
        data: {
          id: cp.id
        }
      )
      OpenStruct.new(ok: true, errors: [])
    end
  end
end

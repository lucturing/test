module Mutations
  class DeleteCounterparty < BaseMutation
    description 'Delete a counterparty'

    argument :id, ID, required: true

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name: nil)
      unless current_user
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      cp = current_user.counterparties.find_by(id: id)

      unless cp
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('id', 'could not be found')]
          )
        )
      end
      Counterparties::Destroyer.new(counterparty: cp, user: current_user)
        .process

      OpenStruct.new(ok: true, errors: [])
    end
  end
end

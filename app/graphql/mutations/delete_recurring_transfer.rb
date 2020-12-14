module Mutations
  class DeleteRecurringTransfer < BaseMutation
    description 'Delete a recurring transfer'

    argument :id, ID, required: true

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      xfer =
        RecurringTransfer.find_by(
          creator_id: [current_user.id, current_user.partner&.id].compact,
          id: id
        )

      unless xfer
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('id', 'could not be found')]
          )
        )
      end
      RecurringTransfers::Destroyer.new(
        recurring_transfer: xfer, user: current_user
      ).process

      log_event(
        name: 'recurring-transfer-deleted',
        source: 'Mutations::DeleteRecurringTransfer',
        data: { id: xfer.id }
      )

      OpenStruct.new(ok: true, errors: [])
    end
  end
end

module Mutations
  class DeleteBillCounterparty < BaseMutation
    description 'Deletes a bill counterparty'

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

      bcp =
        BillCounterparty.find_by(
          id: id, account_id: current_user.accounts.pluck(:id)
        )

      unless bcp
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if bcp.mark_deleted(deleter: current_user)
        OpenStruct.new(ok: true, errors: [])
      else
        OpenStruct.new(
          ok: false, errors: [error_response('id', 'could not be deleted')]
        )
      end
    end
  end
end

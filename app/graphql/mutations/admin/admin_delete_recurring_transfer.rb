module Mutations
  module Admin
    class AdminDeleteRecurringTransfer < BaseMutation
      description 'Delete a recurring transfer'

      argument :id, ID, required: true

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false, errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        xfer = RecurringTransfer.find_by(creator_id: id)

        unless xfer
          return(
            OpenStruct.new(
              ok: false, errors: [error_response('id', 'could not be found')]
            )
          )
        end
        RecurringTransfers::Destroyer.new(
          recurring_transfer: xfer, user: xfer.creator
        ).process

        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end

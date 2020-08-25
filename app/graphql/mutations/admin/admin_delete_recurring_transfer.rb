module Mutations
  module Admin
    class AdminDeleteRecurringTransfer < BaseMutation
      description 'Delete a recurring transfer'

      argument :id, ID, required: true

      field :recurring_transfer, Types::RecurringTransferType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            OpenStruct.new(
              recurring_transfer: nil,
              errors: [error_response('admin', 'must be signed in')]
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

        OpenStruct.new(recurring_transfer: xfer, errors: [])
      end
    end
  end
end

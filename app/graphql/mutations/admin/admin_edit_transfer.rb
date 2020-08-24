module Mutations
  module Admin
    class AdminEditTransfer < BaseMutation
      description 'Edit a transfer'

      argument :tran_id, ID, required: true
      argument :cancel_now, Boolean, required: true

      field :errors, [Types::ErrorType], null: true
      field :transfer, Types::TransferType, null: true

      def resolve(tran_id:, cancel_now:)
        unless current_admin
          return(
            OpenStruct.new(
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        if cancel_now
          transfer = Transfer.find_by(id: tran_id)
          transfer.cancel!(by_user: false)
        end
        OpenStruct.new(errors: [], transfer: transfer)
      end
    end
  end
end

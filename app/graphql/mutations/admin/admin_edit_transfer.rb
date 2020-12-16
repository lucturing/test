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

        AdminLog.create(
          action: 'Mutations::Admin::AdminEditTransfer',
          params: { id: tran_id, cancel_now: cancel_now },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        if cancel_now
          transfer = ::Transfer.find_by(id: tran_id)
          transfer.cancel!(by_user: false)
        end
        OpenStruct.new(errors: [], transfer: transfer)
      end
    end
  end
end

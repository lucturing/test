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

        xfer = RecurringTransfer.find_by(id: id)
        AdminLog.create(
          action: 'Mutations::Admin::AdminDeleteRecurringTransfer',
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        unless xfer
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end
        RecurringTransfers::Destroyer.new(
          recurring_transfer: xfer,
          user: xfer.creator
        ).process

        OpenStruct.new(recurring_transfer: xfer, errors: [])
      end
    end
  end
end

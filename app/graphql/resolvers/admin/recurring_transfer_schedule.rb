module Resolvers
  module Admin
    class RecurringTransferSchedule < BaseResolver
      type [String], null: true

      argument :rec_tran_id, ID, required: true

      def resolve(rec_tran_id:)
        return nil unless current_admin

        xfer = ::RecurringTransfer.find_by(id: rec_tran_id)
        return nil unless xfer

        AdminLog.create(
          action: 'Resolvers::Admin::RecurringTransferSchedule',
          params: { id: xfer.id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::RecurringTransfers::Schedule.new(recurring_transfer: xfer).list.map(
          &:iso8601
        )
      end
    end
  end
end

module Resolvers
  module Admin
    class RecurringTransferSchedule < BaseResolver
      type [String], null: true

      argument :rec_tran_id, ID, required: true

      def resolve(rec_tran_id:)
        return nil unless current_admin

        xfer = RecurringTransfer.find_by(id: rec_tran_id)
        return nil unless xfer

        ::RecurringTransfers::Schedule.new(recurring_transfer: xfer).list.map(
          &:iso8601
        )
      end
    end
  end
end

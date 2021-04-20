module Resolvers
  module Admin
    class RecurringTransfer < BaseResolver
      type Types::AdminRecurringTransferType, null: true

      argument :rec_xfer_id, ID, required: true

      def resolve(rec_xfer_id:)
        return ::RecurringTransfer.none unless current_admin

        ::RecurringTransfer.find_by(id: rec_xfer_id)
      end
    end
  end
end

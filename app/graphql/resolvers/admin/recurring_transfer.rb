module Resolvers
  module Admin
    class RecurringTransfer < BaseResolver
      type Types::AdminRecurringTransferType, null: true

      argument :id, ID, required: true

      def resolve(id:)
        return ::RecurringTransfer.none unless current_admin

        ::RecurringTransfer.find_by(id: id)
      end
    end
  end
end

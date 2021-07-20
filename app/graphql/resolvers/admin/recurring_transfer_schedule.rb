module Resolvers
  module Admin
    class RecurringTransferSchedule < BaseResolver
      type [GraphQL::Types::ISO8601Date], null: true

      argument :rec_tran_id, ID, required: true

      def resolve(rec_tran_id:)
        return nil unless current_admin

        xfer = ::RecurringTransfer.find_by(id: rec_tran_id)
        return nil unless xfer

        ::RecurringSchedule.new(obj: xfer).list
      end
    end
  end
end

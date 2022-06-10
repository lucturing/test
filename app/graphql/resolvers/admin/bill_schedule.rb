module Resolvers
  module Admin
    class BillSchedule < BaseResolver
      type [GraphQL::Types::ISO8601Date], null: true

      argument :bill_id, ID, required: true

      def resolve(bill_id:)
        return nil unless current_admin

        bill = ::Bill.find_by(id: bill_id)
        return nil unless bill

        ::RecurringSchedule.new(obj: bill).list
      end
    end
  end
end

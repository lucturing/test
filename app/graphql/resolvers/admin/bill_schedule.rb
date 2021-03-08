module Resolvers
  module Admin
    class BillSchedule < BaseResolver
      type [String], null: true

      argument :bill_id, ID, required: true

      def resolve(bill_id:)
        return nil unless current_admin

        bill = ::Bill.find_by(id: bill_id)
        return nil unless bill

        ::Bills::Schedule.new(bill: bill).list.map(&:iso8601)
      end
    end
  end
end

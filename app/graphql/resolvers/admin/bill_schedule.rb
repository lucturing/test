module Resolvers
  module Admin
    class BillSchedule < BaseResolver
      type [String], null: true

      argument :bill_id, ID, required: true

      def resolve(bill_id:)
        return nil unless current_admin

        bill = ::Bill.find_by(id: bill_id)
        return nil unless bill

        AdminLog.create(
          action: 'Resolvers::Admin::BillSchedule',
          params: { id: bill.id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::Bills::Schedule.new(bill: bill).list.map(&:iso8601)
      end
    end
  end
end

module Resolvers
  module Admin
    class Bill < BaseResolver
      argument :id, ID, required: true

      type Types::BillType, null: true

      def resolve(id:)
        return nil unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::Bill',
          params: {
            bill_id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::Bill.find_by(id: id)
      end
    end
  end
end

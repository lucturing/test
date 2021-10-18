module Resolvers
  module Admin
    class Accounts < BaseResolver
      argument :ids, [ID], required: true
      type [Types::AdminAccountType], null: true

      def resolve(ids:)
        return ::Account.none unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::Accounts',
          params: {
            ids: ids
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        ::Account.where(id: ids)
      end
    end
  end
end

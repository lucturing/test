module Resolvers
  module Admin
    class Users < BaseResolver
      argument :ids, [ID], required: true

      type [Types::AdminUserType], null: true

      def resolve(ids:)
        return ::User.none unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::Users',
          params: { ids: ids },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        User.where(id: ids)
      end
    end
  end
end

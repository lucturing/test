module Resolvers
  module Admin
    class User < BaseResolver
      argument :id, ID, required: true
      type Types::AdminUserType, null: true

      def resolve(id:)
        return nil unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::User',
          params: { id: id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::User.find_by(id: id)
      end
    end
  end
end

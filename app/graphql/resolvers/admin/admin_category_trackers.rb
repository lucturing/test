module Resolvers
  module Admin
    class AdminCategoryTrackers < BaseResolver
      type [Types::CategoryTrackingType], null: true

      argument :user_id, ID, required: true

      def resolve(user_id:)
        return nil unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::AdminCategoryTrackers',
          params: { id: user_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        user = ::User.find_by(id: user_id)

        ct =
          CategoryTracking.where(
            creator_id: [user.id, user.partner&.id].compact
          )
      end
    end
  end
end

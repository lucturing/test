module Resolvers
  module Admin
    class AdminCategoryTrackings < BaseResolver
      type [Types::CategoryTrackingType], null: true

      argument :user_id, ID, required: true
      argument :team_id, ID, required: false

      def resolve(user_id:, team_id: nil)
        return ::CategoryTracking.none unless current_admin && user_id
        AdminLog.create(
          action: 'Resolvers::Admin::AdminCategoryTrackings',
          params: {
            user_id: user_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        user = ::User.find_by(id: user_id)
        category_ids =
          if team_id.present?
            Category.where(team_id: team_id).pluck(:id)
          else
            Category.for_user(user).pluck(:id)
          end

        CategoryTracking.where(
          creator_id: [user.id, user.partner&.id].compact,
          category_id: category_ids
        )
      end
    end
  end
end

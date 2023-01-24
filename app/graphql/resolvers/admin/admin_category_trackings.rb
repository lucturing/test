module Resolvers
  module Admin
    class AdminCategoryTrackings < BaseResolver
      type [Types::CategoryTrackingType], null: true

      argument :user_id, ID, required: true
      argument :team_id, ID, required: false

      def resolve(user_id:, team_id: nil)
        user = ::User.find_by(id: user_id)
        return ::CategoryTracking.none unless current_admin && user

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

        team = user.teams.find_by(id: team_id)
        return ::CategoryTracking.none unless team

        CategoryTracking.where(
          creator_id: user.me_and_partners.map(&:id),
          category_id: team.categories.pluck(:id)
        )
      end
    end
  end
end

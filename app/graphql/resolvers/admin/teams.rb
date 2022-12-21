module Resolvers
  module Admin
    class Teams < BaseResolver
      type [Types::AdminTeamType], null: true

      argument :id, ID, required: true

      def resolve(id:)
        return ::Team.none unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::Teams',
          params: {
            team_id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        user = ::User.find_by(id: id)
        return ::Team.none unless user

        user.teams
      end
    end
  end
end

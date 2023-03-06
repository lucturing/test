module Resolvers
  module Admin
    class Team < BaseResolver
      type [Types::AdminTeamType], null: true

      argument :id, ID, required: true

      def resolve(id:)
        return nil unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::Teams',
          params: {
            team_id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        ::Team.find_by(id: id)
      end
    end
  end
end

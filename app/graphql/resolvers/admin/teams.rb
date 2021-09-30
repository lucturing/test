module Resolvers
  class Teams < BaseResolver
    type [Types::AdminTeamType], null: true

    argument :id, ID, required: true

    def resolve(id:)
      return Team.none unless current_admin

      AdminLog.create(
        action: 'Resolvers::Admin::Teams',
        params: {
          ids: ids
        },
        admin: current_admin,
        ip_address: context.dig(:log_params, :ip_address),
        browser: context.dig(:log_params, :browser)
      )

      ::Team.where(id: id)
    end
  end
end

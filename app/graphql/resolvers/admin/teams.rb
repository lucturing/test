module Resolvers
  module Admin
    class Teams < BaseResolver
      type [Types::AdminTeamType], null: true

      argument :user_ids, [ID], required: true

      def resolve(user_ids:)
        return ::Team.none unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::Teams',
          params: {
            user_ids: user_ids
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        users = ::User.where(id: user_ids)
        return ::Team.none unless users

        users.map { |u| u.teams }.flatten.uniq
      end
    end
  end
end

module Resolvers
  module Admin
    class AdminPushRollups < BaseResolver
      PER_PAGE = 50
      argument :user_id, ID, required: true
      argument :page, Integer, required: false

      type Types::AdminPushRollupsPaginationType, null: true

      def resolve(user_id:, page: 1)
        return ::PushRollup.none unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::AdminPushRollups',
          params: { id: user_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        user = ::User.find_by(id: user_id)
        push_rollups = user.push_rollups
        OpenStruct.new(
          push_rollups: push_rollups.paginate(page: page, per_page: PER_PAGE),
          page_count: (push_rollups.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end

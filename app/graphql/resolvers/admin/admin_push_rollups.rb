module Resolvers
  module Admin
    class AdminPushRollups < BaseResolver
      PER_PAGE = 50
      type Types::AdminPushRollupsPaginationType, null: true

      argument :user_id, ID, required: true
      argument :page, Integer, required: false

      def resolve(user_id:, page: 1)
        unless current_admin
          return OpenStruct.new(push_rollups: ::PushRollup.none, page_count: 1)
        end

        AdminLog.create(
          action: 'Resolvers::Admin::AdminPushRollups',
          params: { id: user_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        user = ::User.find_by(id: user_id)

        OpenStruct.new(
          push_rollups:
            user.push_rollups.order(created_at: :desc).paginate(
              page: page, per_page: PER_PAGE
            ),
          page_count: (user.push_rollups.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end

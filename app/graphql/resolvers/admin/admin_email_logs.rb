module Resolvers
  module Admin
    class AdminEmailLogs < BaseResolver
      PER_PAGE = 50
      type Types::AdminEmailLogPaginationType, null: true

      argument :user_id, ID, required: true
      argument :page, Integer, required: false

      def resolve(user_id:, page: 1)
        unless current_admin
          return OpenStruct.new(email_logs: ::EmailLog.none, page_count: 1)
        end

        AdminLog.create(
          action: 'Resolvers::Admin::AdminEmailLogs',
          params: { id: user_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        user = ::User.find_by(id: user_id)

        OpenStruct.new(
          email_logs:
            user.email_logs.order(created_at: :desc).paginate(
              page: page, per_page: PER_PAGE
            ),
          page_count: (user.email_logs.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end

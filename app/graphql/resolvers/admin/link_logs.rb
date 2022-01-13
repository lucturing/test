module Resolvers
  module Admin
    class LinkLogs < BaseResolver
      PER_PAGE = 50
      argument :ids, [ID], required: true
      argument :page, Integer, required: false

      type Types::LinkLogPaginationType, null: true

      def resolve(ids: [], page: 1)
        unless current_admin
          return OpenStruct.new(link_logs: ::LinkLog.none, page_count: 1)
        end

        AdminLog.create(
          action: 'Resolvers::Admin:::LinkLogs',
          params: {
            ids: ids,
            page: page
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        logs = ::LinkLog.where(user_id: ids)

        unless logs.present?
          return OpenStruct.new(link_logs: ::LinkLog.none, page_count: 1)
        end

        OpenStruct.new(
          link_logs:
            logs
              .order(created_at: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (logs.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end

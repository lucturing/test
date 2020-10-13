module Resolvers
  module Admin
    class Users < BaseResolver
      PER_PAGE = 50
      argument :ids, [ID], required: false
      argument :page, Integer, required: false
      type Types::AdminUsersPaginationType, null: true

      def resolve(ids: [], page: 1)
        unless current_admin
          return OpenStruct.new(users: ::User.none, page_count: 1)
        end
        AdminLog.create(
          action: 'Resolvers::Admin::Users',
          params: { ids: ids },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        if ids.present?
          return OpenStruct.new(users: ::User.where(id: ids), page_count: 1)
        end

        users = ::User.order(created_at: :desc)
        OpenStruct.new(
          users: users.paginate(page: page, per_page: PER_PAGE),
          page_count: (users.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end

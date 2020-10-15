module Resolvers
  module Admin
    class Users < BaseResolver
      PER_PAGE = 50
      argument :ids, [ID], required: false
      argument :page, Integer, required: false
      argument :search, String, required: false
      type Types::AdminUsersPaginationType, null: true

      def resolve(ids: [], page: 1, search: nil)
        unless current_admin
          return OpenStruct.new(users: ::User.none, page_count: 1)
        end
        AdminLog.create(
          action: 'Resolvers::Admin::Users',
          params: { ids: ids, page: page, search: search },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        if ids.present?
          return(
            OpenStruct.new(
              users: ::User.where(id: ids).order(created_at: :desc),
              page_count: 1
            )
          )
        end

        users = ::User.none
        if search.present?
          search_param = "%#{search}%"
          pfm_user_ids =
            PfmUser.where(
              'email ILIKE ? OR first_name ILIKE ? or last_name ILIKE ?',
              search_param,
              search_param,
              search_param
            ).pluck(:id)
          users = ::User.where(pfm_user_id: pfm_user_ids)
        else
          users = ::User.all
        end.order(created_at: :desc)

        OpenStruct.new(
          users: users.paginate(page: page, per_page: PER_PAGE),
          page_count: (users.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end

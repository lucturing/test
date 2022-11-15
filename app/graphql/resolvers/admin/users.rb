module Resolvers
  module Admin
    class Users < BaseResolver
      PER_PAGE = 50
      argument :ids, [ID], required: false
      argument :page, Integer, required: false
      argument :search, String, required: false
      argument :concierge_id, ID, required: false
      argument :primary_only, Boolean, required: false
      type Types::AdminUsersPaginationType, null: true

      def resolve(
        ids: [],
        page: 1,
        search: nil,
        concierge_id: nil,
        primary_only: false
      )
        unless current_admin
          return(
            OpenStruct.new(users: ::User.none, page_count: 1, user_count: 0)
          )
        end
        AdminLog.create(
          action: 'Resolvers::Admin::Users',
          params: {
            ids: ids,
            page: page,
            search: search
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        user_count = ::User.count

        if ids.present?
          users = ::User.where(id: ids)
          return(
            OpenStruct.new(
              users: users.order(created_at: :desc),
              page_count: 1,
              user_count: users.count
            )
          )
        end

        users = ::User.none
        if search.present?
          if search.include?('acct_')
            # account search
            users = ::User.where(id: ::Account.find_by(tp_id: search)&.user_ids)
          elsif search.include?('psn_')
            # person search
            users =
              ::User.where(
                id: AccountOwnership.find_by(tp_owner_id: search)&.user_id
              )
          elsif search.include?('aact_')
            # account application search
            users =
              ::User.where(
                id: ::AccountApplication.find_by(tp_id: search)&.user_ids
              )
          elsif search == 'closed' || search == 'open'
            users = ::User.all

            # users.joins(:accounts).where(accounts: { status: search })
            users =
              ::User.where(id: ::Account.where(status: search).pluck(:user_id))
          elsif search !~ /\D/
            users = ::User.where(id: search)
          else
            search_param = "%#{search}%"
            pfm_user_ids =
              PfmUser
                .where(
                  'email ILIKE ? OR first_name ILIKE ? or last_name ILIKE ? or first_name || \' \' || last_name ILIKE ?',
                  search_param,
                  search_param,
                  search_param,
                  search_param
                )
                .pluck(:id)

            user_ids =
              Profile
                .where('legal_first_name ILIKE ?', search_param)
                .pluck(:user_id)
            users =
              ::User
                .where(pfm_user_id: pfm_user_ids)
                .or(::User.where(id: user_ids))
          end
        else
          users = ::User.all
        end

        users = users.where(concierge_id: concierge_id) if concierge_id
        users = users.where(user_type: 'primary') if primary_only

        OpenStruct.new(
          users:
            users
              .order(created_at: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (users.count.to_f / PER_PAGE).ceil,
          users_count: users.count
        )
      end
    end
  end
end

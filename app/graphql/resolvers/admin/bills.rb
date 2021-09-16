module Resolvers
  module Admin
    class Bills < BaseResolver
      PER_PAGE = 50
      type Types::AdminBillsPaginationType, null: true
      argument :account_id, ID, required: true
      argument :page, Integer, required: false

      def resolve(account_id:, page: 1)
        unless current_admin
          return OpenStruct.new(bills: ::Bill.none, page_count: 1)
        end

        AdminLog.create(
          action: 'Resolvers::Admin::Bills',
          params: {
            account_id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        account = ::Account.find(account_id)
        OpenStruct.new(
          bills:
            account
              .bills
              .order(created_at: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (account.bills.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end

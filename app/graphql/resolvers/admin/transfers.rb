module Resolvers
  module Admin
    class Transfers < BaseResolver
      PER_PAGE = 50
      type Types::AdminTransfersPaginationType, null: true

      argument :account_id, ID, required: true
      argument :page, Integer, required: false

      def resolve(account_id:, page: 1)
        unless current_admin
          return OpenStruct.new(transfers: ::Transfer.none, page_count: 1)
        end
        account = ::Account.find_by(id: account_id)

        unless account
          return OpenStruct.new(transfers: ::Transfer.none, page_count: 1)
        end

        AdminLog.create(
          action: 'Resolvers::Admin::Transfers',
          params: {
            id: account_id,
            page: page
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        xfers = ::Transfer.where(account: account).order(id: :desc)

        OpenStruct.new(
          transfers: xfers.paginate(page: page, per_page: PER_PAGE),
          page_count: (xfers.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end

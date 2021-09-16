module Resolvers
  module Admin
    class AccountBalances < BaseResolver
      argument :id, ID, required: true
      type Types::AccountBalancesType, null: true

      def resolve(id:)
        return nil unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::AccountBalances',
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        account = ::Account.find_by(id: id)
        account ? account.balances : nil
      end
    end
  end
end

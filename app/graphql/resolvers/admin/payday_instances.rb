module Resolvers
  module Admin
    class PaydayInstances < BaseResolver
      type [Types::PaydayInstanceType], null: true

      argument :account_id, ID, required: true

      def resolve(account_id:)
        return ::PaydayInstance.none unless current_admin

        account = ::Account.find_by(id: account_id)

        ::PaydayInstance.none unless account

        AdminLog.create(
          action: 'Resolvers::Admin::PaydayInstances',
          params: {
            id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::PaydayInstance
          .joins(paycheck: :account)
          .where(paycheck: { account: account })
      end
    end
  end
end

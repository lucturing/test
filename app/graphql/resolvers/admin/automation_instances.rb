module Resolvers
  module Admin
    class AutomationInstances < BaseResolver
      type [Types::AutomationInstanceType], null: true

      argument :account_id, ID, required: true

      def resolve(account_id:)
        return ::AutomationInstance.none unless current_admin

        account = ::Account.find_by(id: account_id)

        ::AutomationInstance.none unless account

        AdminLog.create(
          action: 'Resolvers::Admin::AutomationInstances',
          params: {
            id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::AutomationInstance
          .joins(automation: :account)
          .where(automation: { account: account })
      end
    end
  end
end

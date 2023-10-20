module Resolvers
  module Admin
    class Automations < BaseResolver
      type [Types::AdminAutomationType], null: true

      argument :account_id, ID, required: true

      def resolve(account_id:)
        return ::Automation.none unless current_admin

        account = ::Account.find_by(id: account_id)

        ::Automation.none unless account

        AdminLog.create(
          action: 'Resolvers::Admin::Automations',
          params: {
            id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        ::Automation.where(account: account)
      end
    end
  end
end

module Resolvers
  module Admin
    class RecurringItemStreams < BaseResolver
      type [Types::RecurringItemStreamType], null: true

      argument :account_id, ID, required: true
      argument :filter, String, required: false

      def resolve(account_id:, filter: 'paychecks')
        return RecurringItemStream.none unless current_admin

        account = ::Account.find_by(id: account_id)

        RecurringItemStream.none unless account

        AdminLog.create(
          action: 'Resolvers::Admin::RecurringItemStreams',
          params: {
            id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        base = RecurringItemStream.where(source: account)
        if filter == 'paychecks'
          return base.paycheck_suggestions
        elsif filter == 'bills'
          base.bill_suggestions
        else
          base
        end
      end
    end
  end
end

module Resolvers
  module Admin
    class ConversationFilterCounts < BaseResolver
      type [Types::ConversationFilterType], null: true

      def resolve
        return nil unless current_admin

        convos = ::Conversation.where(helpdesk: true)

        [
          {
            title: 'Unread',
            count:
              ::Conversation.where(
                helpdesk: true,
                status: 'unread',
                code: [
                  ::Conversation::SUPPORT_CODE,
                  ::Conversation::LOCKED_CODE
                ]
              ).count,
            filterable_value: 'unread'
          },
          {
            title: 'Waiting on User',
            count: convos.waiting_on_user.count,
            filterable_value: 'waiting on user'
          },
          {
            title: 'Waiting on CX',
            count: convos.waiting_on_cx.count,
            filterable_value: 'waiting on cx'
          },
          {
            title: 'Escalated',
            count: convos.escalated_triage.count + convos.escalated_fraud.count,
            filterable_value: 'escalated'
          },
          {
            title: 'Waiting on Product',
            count: convos.waiting_on_prod.count,
            filterable_value: 'waiting on prod'
          },
          {
            title: 'Waiting on Plaid',
            count: convos.waiting_on_plaid.count,
            filterable_value: 'waiting on plaid'
          },
          {
            title: 'Waiting on TP',
            count: convos.waiting_on_treasury_prime.count,
            filterable_value: 'waiting on treasury prime'
          },
          {
            title: 'Waiting on PM',
            count: convos.waiting_on_piermont.count,
            filterable_value: 'waiting on piermont'
          },
          {
            title: 'TP Responded',
            count: convos.tp_responded.count,
            filterable_value: 'tp responded'
          },
          {
            title: 'Reminders',
            count: convos.reminder.count,
            filterable_value: 'reminder'
          }
        ]
      end
    end
  end
end

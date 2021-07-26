module Activity
  module Accounts
    class LowBalanceUpdate < Activity::Base
      EVENT = 'low_balance_update'
      include ApplicationHelper
      include Activity::Concerns::LimitedSend

      def process
        limit_send do
          alert =
            Alert.create(
              user: user,
              title: title,
              subtitle: body,
              event: EVENT
            ) unless has_undismissed_alert?

          if user&.push_balance_updates
            PushNotifications::Creator.new(
              user: user,
              title: title,
              body: body,
              event: EVENT,
              meta: meta.merge(grouping: 'move_money', alert_id: alert&.id),
              no_rollup: true
            ).create
          end
        end
      end

      def process_async
        process
      end

      def title
        '⚠️ Low Balance Alert'
      end

      def body
        'Your Zeta Joint Cards balance is under $40. Top up your account.'
      end
    end
  end
end

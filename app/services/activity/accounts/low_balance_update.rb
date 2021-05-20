module Activity
  module Accounts
    class LowBalanceUpdate < Activity::Base
      include ApplicationHelper
      EVENT = 'low_balance_update'

      def process
        alert =
          Alert.create(user: user, title: title, subtitle: body, event: EVENT)

        if user&.push_balance_updates
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta: meta.merge(grouping: 'move_money', alert_id: alert.id),
            no_rollup: true
          ).create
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

module Activity
  module Accounts
    class LowBalanceUpdate < Activity::Base
      include ApplicationHelper
      EVENT = 'low_balance_update'

      def process
        return if alerted_thrice_or_more? || alerted_this_week?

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

      def alerted_this_week?
        Alert.where(event: EVENT, user: user).where(
          'created_at > ?',
          1.week.ago
        ).exists?
      end

      def alerted_thrice_or_more?
        # TODO: Need a timeframe/trigger from product for when this should reset
        Alert.where(event: EVENT, user: user).count >= 3
      end
    end
  end
end

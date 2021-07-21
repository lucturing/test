module Activity
  module Accounts
    class LowBillReserveUpdate < Activity::Base
      EVENT = 'low_bill_reserve_update'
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

          if user.push_balance_updates
            PushNotifications::Creator.new(
              user: user,
              title: title,
              body: body,
              event: EVENT,
              meta: meta.merge(grouping: 'move_money', alert_id: alert&.id),
              no_rollup: true,
              priority: 'high'
            ).create
          end
        end
      end

      def process_async
        process
      end

      private

      def title
        'Action Recommended: Low bill reserve 🚨'
      end

      def body
        'Is now a good time to add more funds?'
      end
    end
  end
end

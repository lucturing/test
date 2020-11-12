module Activity
  module Accounts
    class LowBillReserveUpdate < Activity::Base
      include ApplicationHelper

      EVENT = 'low_bill_reserve_update'

      def process
        if user.push_balance_updates
          PushNotifications::Creator.new(
            user: user,
            title: "☀️ Morning #{user.first_name}",
            body:
              "Your Zeta Joint Account balance is $#{
                cents_to_dollars(meta['balance'])
              } and your bill reserve is low. Tap to add funds.",
            event: EVENT,
            meta: meta.merge(grouping: 'move_money'),
            no_rollup: true
          ).create
        end
      end

      def process_async
        process
      end
    end
  end
end

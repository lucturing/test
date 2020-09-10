module Activity
  module Accounts
    class LowBillReserveUpdate < Activity::Base
      include ApplicationHelper

      EVENT = 'low_bill_reserve_update'

      def process
        if user.push_balance_updates
          PushNotifications::Creator.new(
            user: user,
            title: 'Top up your bill reserve.',
            body:
              'Your bill reserve is below the target, tap to send money to your Zeta account. 🧾',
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

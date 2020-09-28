module Activity
  module Accounts
    class LowBalanceUpdate < Activity::Base
      include ApplicationHelper
      EVENT = 'low_balance_update'

      def process
        if user&.push_balance_updates
          PushNotifications::Creator.new(
            user: user,
            title: 'Low balance',
            body:
              "Your balance is #{
                cents_to_dollars(meta['balance']).to_s.gsub('-', '-$')
              }. Tap to send money to your Zeta account 🧾",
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

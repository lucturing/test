module Activity
  module Accounts
    class LowBalanceUpdate < Activity::Base
      EVENT = 'low_balance_update'

      def process
        PushNotifications::Creator.new(
          user: user,
          title: "Low balance",
          body: "Send money to your Zeta account",
          event: EVENT,
          meta: meta.merge(grouping: 'move_money')
        ).create if user.push_balance_updates
      end

      def process_async
        process
      end
    end
  end
end
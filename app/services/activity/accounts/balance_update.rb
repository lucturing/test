module Activity
  module Accounts
    class BalanceUpdate < Activity::Base
      include ApplicationHelper

      EVENT = 'balance_update'

      def process
        if user.push_balance_updates
          PushNotifications::Creator.new(
            user: user,
            title: "☀️ Morning #{user.first_name}",
            body:
              "Your checking balance is $#{
                cents_to_dollars(meta['balance'])
              } on #{Time.now.utc.strftime('%b %d')}",
            event: EVENT,
            meta: meta.merge(grouping: 'overview'),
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

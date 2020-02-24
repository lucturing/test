module Activity
  module Transactions
    class FirstAccountTransaction < Activity::Base
      EVENT = 'first_account_transaction'

      def process
        PushNotifications::Creator.new(
          user: user,
          title: 'Yay',
          body: 'You spent money',
          event: EVENT,
          meta: meta
        ).create
        notify_partner if user.partner
      end

      def process_async
        process
      end

      def notify_partner
        PushNotifications::Creator.new(
          user: user.partner,
          title: 'Yay',
          body: 'You spent money',
          event: EVENT,
          meta: meta
        ).create
      end
    end
  end
end
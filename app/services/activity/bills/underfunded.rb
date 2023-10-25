module Activity
  module Bills
    class Underfunded < Activity::Base
      include ApplicationHelper
      EVENT = 'bill_underfunded'

      def bill
        @bill ||= Bill.find_by(id: meta['bill_id'])
      end

      def process
        PushNotifications::Creator.new(
          user: user,
          title: "Your #{bill.name} bill is underfunded",
          body: 'Tap here to go to your Bill Reserve',
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: meta.merge(grouping: 'bills')
        ).create
      end

      def process_async
        process
      end

      def skipper
        bill_payment.skipped_by || bill_payment.canceler
      end
    end
  end
end

module Activity
  module Holidays
    class FundReminder < Activity::Base
      include ApplicationHelper
      EVENT = 'bank_holiday'

      def process
        return false unless Date.tomorrow.bank_holiday?

        PushNotifications::Creator.new(
          user: user,
          title: 'Tomorrow is a bank holiday',
          body:
            'Transfers in and out of your Zeta account may be delayed by up to one business day.',
          event: EVENT,
          meta: meta,
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end
    end
  end
end

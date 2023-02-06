module Activity
  module Holidays
    class BankHoliday < Activity::Base
      include ApplicationHelper
      EVENT = 'bank_holiday'

      def process
        holidate = Date.current + 1.day
        return false if holidate.on_weekend?
        return false unless holidate.bank_holiday?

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

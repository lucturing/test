module Activity
  module CheckDeposits
    class DepositError < Activity::Base
      EVENT = 'check_deposit_error'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        PushNotifications::Creator.new(
          user: user,
          title: 'Check Error',
          body: 'There was an error with your check image',
          event: EVENT,
          meta: meta.merge(grouping: 'check_deposit'),
          no_rollup: true
        ).create
      end

      def process_async
        process
      end
    end
  end
end

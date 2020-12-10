module Activity
  module CheckDeposits
    class DepositError < Activity::Base
      include ApplicationHelper
      EVENT = 'check_deposit_error'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        Alert.create(
          user: user,
          title: 'Your check had an error',
          subtitle: 'There was an error with your check image.',
          event: EVENT,
          meta: meta.merge(grouping: 'check_deposit')
        )
        PushNotifications::Creator.new(
          user: user,
          title: 'Your check had an error',
          body:
            "There was an error with your $#{
              cents_to_dollars(deposit.amount_in_cents)
            } check image. Tap here to take another photo and resend.",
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

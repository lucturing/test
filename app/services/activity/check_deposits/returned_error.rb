module Activity
  module CheckDeposits
    class ReturnedError < Activity::Base
      EVENT = 'check_deposit_returned_error'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        PushNotifications::Creator.new(
          user: user,
          title: 'Check Returned',
          body:
            'The check you deposited was returned by the issuing bank. Tap for more details.',
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'check_deposit_returned',
              id: deposit.id,
              tran_id: deposit.trans.order(:created_at).last&.id
            ),
          no_rollup: true
        ).create
      end

      def process_async
        process
      end
    end
  end
end

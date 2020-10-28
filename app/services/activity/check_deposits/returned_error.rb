module Activity
  module CheckDeposits
    class ReturnedError < Activity::Base
      EVENT = 'check_deposit_returned_error'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        # implement user notification
      end

      def process_async
        process
      end
    end
  end
end

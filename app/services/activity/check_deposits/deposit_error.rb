module Activity
  module CheckDeposits
    class DepositError < Activity::Base
      EVENT = 'check_deposit_error'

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

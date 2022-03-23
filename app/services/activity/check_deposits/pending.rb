module Activity
  module CheckDeposits
    class Pending < Activity::Base
      EVENT = 'check_deposit_pending'

      def deposit
        @deposit ||= CheckDeposit.find_by(id: meta['id'])
      end

      def process
        # deposit
        #   .account
        #   .users
        #   .each do |u|
        #     CheckDepositMailer.submitted(check_deposit: deposit, user: u)
        #       .deliver
        #   end
      end

      def process_async
        process
      end
    end
  end
end

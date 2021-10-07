module Transfers
  module Responders
    class AccountLockChecker
      attr_reader :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def error
        @error = xfer.tp_error
      end

      def account
        @account = xfer.account
      end

      def process
        return unless xfer.tp_error.present?

        first_xfer = account.transfers.order(:processed_at).first
        if first_xfer.id == xfer.id
          lock_acount if error == 'R01' || 'R02' || 'R03' || 'R04' || 'R20'
        end

        lock_account if account.last_current_balance < 0 && error == 'R01'

        lock_account if error == 'R10' || 'R16'

        def lock_account
          Accounts::Locker.new(account: account).lock
        end
      end
    end
  end
end

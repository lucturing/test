module Transfers
  module Responders
    class AccountLockChecker
      attr_reader :xfer
      delegate :id, :tp_error, :account, to: :xfer

      FIRST_LOCK_CODES = %w[R01 R02 R03 R04 R20]

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        return unless xfer.tp_error.present?

        if first_xfer_failed

        elsif negative_balance_failed

        elsif real_bad_fail

        end
      end

      def first_xfer_failed
        first_xfer = Transfer.where(account: account).order(:processed_at).first
        lock_account if tp_error.in?(FIRST_LOCKCODES) if first_xfer == xfer.id
      end

      def negative_balance_failed
        lock_account if account.last_current_balance < 0 && error == 'R01'
      end

      def real_bad_fail
        lock_account if error == 'R10' || 'R16'
      end

      def lock_account
        Accounts::Locker.new(account: account).lock
      end
    end
  end
end

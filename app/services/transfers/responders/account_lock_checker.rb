module Transfers
  module Responders
    class AccountLockChecker
      FIRST_LOCK_CODES = %w[R01 R02 R03 R04 R20]
      HARD_LOCK_CODES = %w[R10 R16]

      attr_reader :xfer
      delegate :id, :tp_error, :account, to: :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        return unless tp_error.present? && !account.miser?

        # @TODO
        # return if account.locked?

        reason = nil
        should_lock = false
        if first_xfer_failed?
          should_lock = true
          reason = 'First transfer for account returned with code'
        elsif negative_balance_failed?
          should_lock = true
          reason = 'Transfer returned for account causing negative balance'
        elsif real_bad_fail?
          should_lock = true
          reason = 'Transfer returned for account with the forbidden code'
        end

        if should_lock
          # @TODO
          # requirements from cx for content

          sendable_content +=
            "\n\nThis message was automated from Zeta. | Zeta ID ##{account.id}"

          sender = Admin.system_account

          email =
            CxEmail.create(
              to: CxEmail::TREASURY_CX_TO,
              from: sender,
              subject: 'Zeta Automated Account Lock',
              content: sendable_content,
              context: 'tp',
              sender: sender,
              direction: 'outbound'
            )

          email.deliver

          SystemLog.create(
            context: 'warn',
            event: 'account_auto_locked',
            message: reason,
            data: {
              transfer_id: xfer.id,
              error_code: tp_error
            },
            object: account
          )
          lock_account
        end
      end

      def first_xfer_failed?
        first_xfer = Transfer.where(account: account).order(:processed_at).first
        tp_error.in?(FIRST_LOCK_CODES) && first_xfer.id == xfer.id
      end

      def negative_balance_failed?
        account.last_current_balance < 0 && tp_error == 'R01'
      end

      def real_bad_fail?
        tp_error.in?(HARD_LOCK_CODES)
      end

      def lock_account
        Accounts::Locker.new(account: account).lock
      end
    end
  end
end

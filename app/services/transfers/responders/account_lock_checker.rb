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
        lock_it_up
      end

      def lock_it_up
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

        return unless should_lock

        internal_message = "Hi CX - account #{account.id} has been locked\n"
        account.users.map do |user|
          internal_message +=
            "\nUser: https://jarvis.askzeta.com/users/show?id=#{user.id}\n"
        end

        internal_message += "\n\n Good Luck."
        CanaryMailer.new.notify(
          subject: 'Zeta Automated Account Lock',
          message: internal_message,
          recipient: CxEmail::TREASURY_CX_TO
        )

        # @TODO
        # requirements from cx for content
        sendable_content +=
          "\n\nThis message was automated from Zeta. | Zeta ID ##{account.id}"

        email =
          CxEmail.create(
            to:
              if ENV['SERVER_ENV'] == 'production'
                CxEmail::TREASURY_CX_TO
              else
                "test+#{ENV['SERVER_ENV']}@askzeta.com"
              end,
            from: CxEmail::DEFAULT_FROM,
            subject: 'Need account locked',
            content: sendable_content,
            context: 'tp',
            sender: Admin.system_account,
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

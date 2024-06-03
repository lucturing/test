module Transfers
  module Responders
    class AccountLockChecker
      FIRST_LOCK_CODES = %w[R02 R03 R04 R20]
      HARD_LOCK_CODES = %w[R09 R10 R16]
      ELIGIBLE_TYPES = %w[ach_credit ach_debit]
      BANK_LOCK_REASON = 'transactions_being_investigated_ACH'

      attr_reader :xfer
      delegate :id, :tp_error, :account, to: :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        lock_it_up
      end

      # Idempotency is locked to the hour
      def is_idempotent?
        begin
          IdempotencyKey.create(
            key:
              "account-locker-#{account.id}-#{Time.current.strftime('%m-%d-%Y-%H')}",
            location: "#{self.class}#lock_it_up"
          ).persisted?
        rescue ActiveRecord::RecordNotUnique
          return false
        end
      end

      def lock_it_up
        return unless tp_error.present? && !account.miser?
        return if account.lock_type == 'hard' # already mega locked
        return unless xfer.limit_type.in?(ELIGIBLE_TYPES)
        reason = nil
        should_lock = false
        if is_first_incoming_xfer_and_failed?
          should_lock = true
          reason = 'First transfer for account returned with code'
        elsif negative_balance_failed?
          should_lock = true
          reason = 'Transfer returned for account causing negative balance'
        elsif real_bad_fail?
          should_lock = true
          reason = 'Transfer returned for account with the forbidden code'
        end

        return unless should_lock && is_idempotent?

        internal_message =
          "Hi CX - account #{account.id} has been locked because #{reason} from Transfer ##{id}\n"
        account.users.map do |user|
          internal_message +=
            "\nUser: https://jarvis.askzeta.com/users/show?id=#{user.id}\n"
        end

        internal_message += "\n\n Good Luck."
        CanaryMailer.notify(
          subject: 'Zeta Automated Account Lock',
          message: internal_message,
          to: CxEmail::INTERNAL_TEAM
        )

        lock_account(reason: reason)
        lock_at_bank if real_bad_fail?

        SystemLog.create(
          context: 'warn',
          event: 'account_auto_locked',
          message: reason,
          data: {
            transfer_id: xfer.id,
            error_code: tp_error
          },
          source: account
        )
      end

      def is_first_incoming_xfer_and_failed?
        return false unless tp_error.in?(FIRST_LOCK_CODES)

        first_incoming_ach =
          Transfer
            .where(from_type: 'Counterparty', account: account)
            .not_canceled
            .order(:processed_at)
            .first

        # If the xfer is an outgoing ACH and fails due to R03 (account not found) or
        # similar, first_incoming_ach will be nil. Ex: Account -> Counterparty fails.
        first_incoming_ach&.id == xfer.id
      end

      def negative_balance_failed?
        account.last_current_balance < 0
      end

      def real_bad_fail?
        tp_error.in?(HARD_LOCK_CODES)
      end

      def lock_account(reason: nil)
        Accounts::Locker
          .new(account: account, lock_type: 'hard', reason: reason)
          .lock(lock_causing_object: xfer, system_locked: true)
      end

      def lock_at_bank
        Accounts::Locker
          .new(account: account)
          .request_bank_lock(reason: BANK_LOCK_REASON)
      end
    end
  end
end

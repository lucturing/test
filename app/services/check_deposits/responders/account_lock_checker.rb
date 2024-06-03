module CheckDeposits
  module Responders
    class AccountLockChecker
      THE_FED = 'consumer affairs'

      attr_reader :check_deposit

      delegate :account, :tp_error, :id, to: :check_deposit

      def initialize(check_deposit:)
        @check_deposit = check_deposit
      end

      def process
        return if account.locked?
        return unless is_lockable_situation?

        Accounts::Locker
          .new(
            account: account,
            lock_type: Accounts::Locker::HARD_KEY,
            reason: reason
          )
          .lock(lock_causing_object: check_deposit, system_locked: true)

        SystemLog.create(
          context: 'warn',
          event: 'account_auto_locked',
          message: reason,
          data: {
            check_deposit_id: id,
            error_code: tp_error
          },
          source: account
        )
      end

      def is_lockable_situation?
        false
        # No longer necessary to lock the account now that check deposit is behind the VIP/DD tier gate.
        # https://askzeta.atlassian.net/browse/ENG-2266
        # check_deposit.tp_status == 'error' &&
        #   check_deposit.tp_error&.downcase&.include?(THE_FED)
      end

      def reason
        'Check Deposit raised extreme error condition'
      end
    end
  end
end

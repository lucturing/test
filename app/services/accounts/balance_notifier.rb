module Accounts
  class BalanceNotifier
    LOW_BALANCE_THRESHOLD = 4000

    attr_reader :account
    attr_reader :user

    delegate :total_balance,
             :bill_reserve_balance,
             :bill_reserve_target_balance,
             :available_checking_balance,
             to: :balances

    def initialize(account:, user:)
      @account = account
      @user = user
    end

    def balances
      @balances ||=
        Accounts::BalancePresenter.new(account: account, force_realtime: true)
          .present
    end

    def process
      return false unless account&.funded?
      return false unless account.initially_funded_at < Date.current
      return false unless user.push_balance_updates

      unless low_account_balance? || low_bill_reserve?
        reset_low_balance_counters
      end

      ActivityEvent.create(
        event: event,
        user: user,
        meta: {
          id: account.id,
          balance: balance,
          transfers_on_hold: transfers_on_hold?,
          check_deposits_on_hold: check_deposits_on_hold?
        }
      )
    end

    private

    def event
      if transfers_on_hold? || check_deposits_on_hold? ||
           credit_transfer_expected? || team_feature_limited?
        return Activity::Accounts::BalanceUpdate::EVENT
      end

      return Activity::Accounts::LowBalanceUpdate::EVENT if low_account_balance?

      if low_bill_reserve?
        return Activity::Accounts::LowBillReserveUpdate::EVENT
      end

      if amount_overdrawn.present?
        return Activity::Accounts::OverdrawnReminder::EVENT
      end

      Activity::Accounts::BalanceUpdate::EVENT
    end

    def balance
      @balance ||=
        case event
        when Activity::Accounts::BalanceUpdate::EVENT
          available_checking_balance
        else
          total_balance
        end
    end

    def low_account_balance?
      total_balance > 0 && total_balance < LOW_BALANCE_THRESHOLD
    end

    def low_bill_reserve?
      bill_reserve_balance < bill_reserve_target_balance
    end

    def amount_overdrawn
      return false unless total_balance < 0
      total_balance.abs
    end

    def transfers_on_hold?
      @transfers_on_hold ||=
        Transfer.external_for_account_on_hold(account: account).present?
    end

    def check_deposits_on_hold?
      @check_deposits_on_hold ||=
        CheckDeposit.for_account_on_hold(account: account).present?
    end

    def credit_transfer_expected?
      @credit_transfer_expected ||=
        account
          .transfers_to
          .ach
          .where.not(status: Transfer::FAILED_STATUSES)
          .where('process_on <= ?', Date.current)
          .where(transaction_appeared_at: nil)
          .exists?
    end

    def team_feature_limited?
      @team_feature_limited ||= account.team&.feature_limited?
    end

    def reset_low_balance_counters
      Caching::Counter.new(
        user,
        scope: Activity::Accounts::LowBalanceUpdate::EVENT
      ).reset!
      Caching::Counter.new(
        user,
        scope: Activity::Accounts::LowBillReserveUpdate::EVENT
      ).reset!
    end
  end
end

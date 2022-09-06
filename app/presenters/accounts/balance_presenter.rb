module Accounts
  class BalancePresenter
    LOW_BALANCE_THRESHOLD = 4000

    attr_reader :account, :force_realtime

    delegate :total_bill_reserve_target,
             :smart_reserve_target,
             :manual_reserve_target,
             to: :bill_reserve_targets

    alias_method :bill_reserve_target_balance, :total_bill_reserve_target

    def initialize(account:, force_realtime: false)
      @account = account
      @force_realtime = force_realtime
    end

    def present
      @present ||=
        OpenStruct.new(
          id: account.id,
          total_current_balance: account.current_balance(realtime: realtime),
          total_balance: balance,
          savings_balance: savings_balance,
          checking_balance: checking_balance,
          available_checking_balance: available_checking_balance,
          bill_reserve_target_balance: bill_reserve_target_balance,
          bill_reserve_balance: bill_reserve_balance,
          smart_reserve_balance: smart_reserve_balance,
          smart_reserve_target: smart_reserve_target,
          manual_reserve_balance: manual_reserve_balance,
          manual_reserve_target: manual_reserve_target,
          last_updated_at: account.last_balance_updates_at
        )
    end

    def realtime
      return true if force_realtime || account.last_balance_updates_at.nil?
      account.last_balance_updates_at > 1.hour.ago
    end

    def balance
      @total ||= account.available_balance(realtime: realtime) || 0
    end

    def goals
      @goals ||= account.goals.active.includes(:ledger_items)
    end

    def subaccounts
      @subaccounts ||= account.subaccounts.active.includes(:ledger_items)
    end

    def bill_reserves
      @bill_reserves ||=
        account.subaccounts.bill_reserve.active.includes(:ledger_items)
    end

    def bill_reserve_manual_balance
      @bill_reserve_manual_balance ||=
        bill_reserves.sum(&:balance_in_cents) || 0
    end
    alias_method :manual_reserve_balance, :bill_reserve_manual_balance

    def savings_balance
      @savings_balance ||= goals.sum(&:balance_in_cents) || 0
    end

    def subaccount_balance
      @subaccount_balance ||= subaccounts.sum(&:balance_in_cents) || 0
    end

    def checking_balance
      balance - subaccount_balance
    end

    def available_checking_balance
      checking_balance - smart_reserve_balance
    end

    def bill_reserve_balance
      return bill_reserve_manual_balance if total_bill_reserve_target == 0
      return 0 if checking_balance <= 0

      bill_reserve_manual_balance + smart_reserve_balance
    end

    def smart_reserve_balance
      @smart_reserve_balance ||=
        if checking_balance >= smart_reserve_target
          smart_reserve_target
        else
          [0, checking_balance].max
        end
    end

    def bill_reserve_targets
      @bill_reserve_targets ||= Bills::ReserveTargets.new(account: account)
    end

    def low_account_balance?
      balance < LOW_BALANCE_THRESHOLD
    end

    def low_bill_reserve?
      bill_reserve_balance < bill_reserve_target_balance
    end

    def account_overdrawn?
      balance < 0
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

    def funds_are_coming?
      transfers_on_hold? || check_deposits_on_hold? || credit_transfer_expected?
    end

    def balance_state
      return 'ok' if funds_are_coming?
      return 'overdrawn' if account_overdrawn?
      return 'low' if low_account_balance?
      return 'low_bill_reserve' if low_bill_reserve?
      return 'ok'
    end
  end
end

module Accounts
  class BalancePresenter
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
        manual_reserve_balance: manual_reserve_target,
        manual_reserve_target: manual_reserve_balance,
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

    def checking_balance
      balance - savings_balance
    end

    def available_checking_balance
      checking_balance - bill_reserve_balance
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

    def bill_info
      @bill_info ||=
        account.users.first.relationships.active&.first&.bill_info ||
          OpenStruct.new(data: [])
    end
  end
end

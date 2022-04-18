module Accounts
  class BalancePresenter
    attr_reader :account, :force_realtime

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
      return 0 if bill_reserve_target_balance == 0
      return 0 if checking_balance <= 0
      if checking_balance >= bill_reserve_target_balance
        bill_reserve_target_balance
      else
        checking_balance
      end
    end

    def bill_reserve_target_balance
      bill_payments_in_reserve_window.pluck(:amount_in_cents).sum.abs +
        bill_info.data.map { |d| d['amountInCents'].to_i }.sum
    end

    def bill_info
      @bill_info ||=
        account.users.first.relationships.active&.last&.bill_info ||
          OpenStruct.new(data: [])
    end

    def bill_payments_in_reserve_window
      account
        .bill_payments
        .not_canceled
        .unpaid
        .where(due_date: 1.month.ago.to_date..account.bill_reserve_window_end)
        .where.not(bill_id: nil)
        .where.not(status: BillPayment::COMOPLETED_STATUS)
    end
  end
end

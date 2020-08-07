module Accounts
  class BalancePresenter
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def present
      OpenStruct.new(
        id: account.id,
        total_current_balance: account.current_balance,
        total_balance: balance,
        savings_balance: savings_balance,
        checking_balance: checking_balance,
        available_checking_balance: available_checking_balance,
        bill_reserve_target_balance: bill_reserve_target_balance,
        bill_reserve_balance: bill_reserve_balance,
        last_updated_at: account.last_balance_updates_at
      )
    end

    def balance
      @total ||= account.available_balance || 0
    end

    def savings_balance
      @savings_balance ||=
        Goal.where(user_ids: account.user_ids.map(&:to_s)).sum(
          &:balance_in_cents
        ) || 0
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
      account.bill_reserve_target_in_cents
    end
  end
end

module Accounts
  class BalancePresenter
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def present
      OpenStruct.new(
        total_balance: balance,
        savings_balance: savings_balance,
        checking_balance: checking_balance,
        bill_reserve_balance: bill_reserve_balance
      )
    end

    def balance
      @total || account.available_balance
    end

    def savings_balance
      @savings_balance ||=
        Goal.where(user_ids: account.user_ids.map(&:to_s)).sum(
          &:balance_in_cents
        )
    end

    def checking_balance
      balance - savings_balance
    end

    def bill_reserve_balance
      0
    end
  end
end

module Accounts
  class BalanceSnapshotter
    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def capture
      existing = BalanceSnapshot.find_by(account: account, recorded_at: Time.now.utc.beginning_of_day)
      if existing
        existing.update(
          balance: account.balance,
          balance_without_pending: account.balance_without_pending
        )
      else
        BalanceSnapshot.create(
          account: account,
          recorded_at: Time.now.utc.beginning_of_day,
          balance: account.balance,
          balance_without_pending: account.balance_without_pending
        )
      end
    rescue ActiveRecord::RecordNotUnique
      BalanceSnapshot.find_by(account: account, recorded_at: Time.now.utc.beginning_of_day).update(
        balance: account.balance,
        balance_without_pending: account.balance_without_pending
      )
    end
  end
end
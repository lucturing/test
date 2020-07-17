module Accounts
  class BalanceSnapshotter
    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def needs_updated
      # more than an hour ago
      account.last_balance_updates_at.to_i < (Time.now.utc - 1.hour).to_i
    end

    def capture
      account.balances if needs_updated
      existing =
        BalanceSnapshot.find_by(
          account: account, recorded_at: Time.now.utc.beginning_of_day
        )
      if existing
        existing.update(
          available_balance: account.last_available_balance,
          current_balance: account.last_current_balance
        )
      else
        BalanceSnapshot.create(
          account: account,
          recorded_at: Time.now.utc.beginning_of_day,
          available_balance: account.last_available_balance,
          current_balance: account.last_current_balance
        )
      end
    rescue ActiveRecord::RecordNotUnique
      BalanceSnapshot.find_by(
        account: account, recorded_at: Time.now.utc.beginning_of_day
      ).update(
        available_balance: account.last_available_balance,
        current_balance: account.last_current_balance
      )
    end
  end
end

module Accounts
  class RollingBalanceUpdater
    DAY_THRESHOLD = 30

    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      if account.rolling_avg_available_amount_in_cents != avg_balance
        account.update(rolling_avg_available_amount_in_cents: avg_balance)
        Limits::Upserter.new(
          limited_object: account,
          context: LimitRestriction::RISK_UPDATED_CONTEXT
        ).process
      end
    end

    def range_start
      if account.first_transaction_at
        days_since_first_tx =
          (Date.today - account.first_transaction_at.to_date).to_i
        if days_since_first_tx > DAY_THRESHOLD
          DAY_THRESHOLD
        else
          days_since_first_tx
        end
      else
        DAY_THRESHOLD
      end.days.ago.beginning_of_day
    end

    private

    def avg_balance
      @avg_balance ||=
        account
          .balance_snapshots
          .where(recorded_at: range_start..Time.current.end_of_day)
          .average(:available_balance)
    end
  end
end

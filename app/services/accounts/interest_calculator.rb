module Accounts
  class InterestCalculator
    INTEREST_RATE = 0.001 # 0.1%

    attr_reader :account, :month, :year

    def initialize(account:, month: 1.month.ago.month, year: 1.month.ago.year)
      @account = account
      @month = month
      @year = year
    end

    def monthly_snapshot
      @monthly_snapshot ||=
        MonthlyAccountSnapshot.find_by(
          account: account,
          month: month,
          year: year
        )
    end

    def save
      monthly_snapshot&.update(interest_amount_in_cents: earned_amount_in_cents)
    end

    def earned_amount_in_cents
      @earned_amount_in_cents ||=
        (((daily_interest.sum / 100).round(2).to_f) * 100).to_i
    end

    def daily_interest
      @daily_interest ||= daily_balances.map { |bal| bal * INTEREST_RATE / 365 }
    end

    def daily_balances
      return @daily_balances if @daily_balances

      db = []
      d = start_date
      while d.to_date <= end_date.to_date
        day_snap =
          BalanceSnapshot.find_by(
            obj: account,
            recorded_at: d.beginning_of_month..d.end_of_month
          )
        last_tx =
          Tran
            .where(
              account: account,
              occurred_at: d.beginning_of_day..d.end_of_day
            )
            .where.not(account_balance_in_cents: nil)
            .where.not(tp_id: nil)
            .order(account_balance_in_cents: :desc)
            .first

        amt =
          day_snap&.eod_source_balance_in_cents || day_snap&.current_balance ||
            last_tx&.account_balance_in_cents || 0

        db << amt
        d += 1
      end
      @daily_balances = db
    end

    def start_date
      @start_date ||= Date.parse("#{year}-#{month}-01").beginning_of_month
    end

    def end_date
      @end_date ||= start_date.end_of_month
    end
  end
end

module Accounts
  class InterestCalculator
    attr_reader :account, :month, :year, :start_date, :end_date

    def initialize(account:, month: 1.month.ago.month, year: 1.month.ago.year)
      @account = account
      @month = month
      @year = year
      @start_date = Date.parse("#{year}-#{month}-01").beginning_of_month
      @end_date = start_date.end_of_month
    end

    def snapshot
      @snapshot ||=
        MonthlyAccountSnapshot.find_by(
          account: account,
          month: month,
          year: year
        )
    end

    def save
      return false unless account.interest_eligible
      snapshot&.update(interest_amount_in_cents: earned_amount_in_cents)
    end

    def earned_amount_in_cents
      @earned_amount_in_cents ||=
        (((daily_interest.sum / 100).round(2).to_f) * 100).to_i
    end

    def interest_rate
      @interest_rate ||= snapshot.interest_rate || account.default_interest_rate
    end

    def daily_interest
      @daily_interest ||= daily_balances.map { |bal| bal * interest_rate / 365 }
    end

    def daily_balances
      return @daily_balances if @daily_balances

      db = []
      d = start_date
      while d.to_date <= end_date.to_date
        day_snap =
          BalanceSnapshot.find_by(
            obj: account,
            recorded_at: d.beginning_of_day..d.end_of_day
          )

        amt =
          day_snap&.eod_source_balance_in_cents || day_snap&.current_balance ||
            0

        db << (amt > 0 ? amt : 0) # dont put in negative numbers
        d += 1.day
      end
      @daily_balances = db
    end
  end
end

module Accounts
  class CycleBalances
    attr_reader :account, :start_date, :end_date

    def initialize(account:, start_date:, end_date:)
      @account = account
      @start_date = start_date
      @end_date = end_date
    end

    def range_start
      month_snapshot.starting_recorded_at
    end

    def range_end
      month_snapshot.ending_recorded_at ||
        month_snapshot.starting_recorded_at.end_of_month
    end

    def month_snapshot
      @month_snapshot ||=
        MonthlyAccountSnapshot.find_by(
          account: account,
          month: start_date.month,
          year: start_date.year
        )
    end

    def opening_current_balance_in_cents
      month_snapshot.starting_current_balance_in_cents
    end

    def ending_current_balance_in_cents
      month_snapshot.ending_current_balance_in_cents
    end
  end
end

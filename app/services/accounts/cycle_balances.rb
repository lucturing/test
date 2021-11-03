module Accounts
  class CycleBalances
    attr_reader :account, :start_date, :end_date

    def initialize(account:, start_date:, end_date:)
      @account = account
      @start_date = start_date
      @end_date = end_date
    end

    def snaps
      @snaps ||=
        account
          .balance_snapshots
          .where(recorded_at: start_date..end_date)
          .order(:recorded_at)
    end

    def opening_current_balance_in_cents
      previous_month_close_snap =
        account.balance_snapshots.find_by(recorded_at: start_date - 1.day)
      return 0 unless previous_month_close_snap.present?
      previous_month_close_snap.current_balance
    end

    def ending_current_balance_in_cents
      return 0 unless snaps.present?
      snaps.last.current_balance
    end

    def average_statement_current_balance_in_cents
      return 0 unless snaps.present?
      (snaps.sum(:current_balance).to_f / snaps.count).to_i
    end
  end
end

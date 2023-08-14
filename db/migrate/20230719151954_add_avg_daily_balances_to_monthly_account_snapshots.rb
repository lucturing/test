class AddAvgDailyBalancesToMonthlyAccountSnapshots < ActiveRecord::Migration[7.0]
  def change
    add_column :monthly_account_snapshots, :avg_daily_balance_in_cents, :integer
    add_column :monthly_account_snapshots, :avg_daily_balance_in_cents_recorded_at, :datetime
  end
end

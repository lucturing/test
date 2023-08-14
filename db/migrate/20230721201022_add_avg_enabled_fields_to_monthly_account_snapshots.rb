class AddAvgEnabledFieldsToMonthlyAccountSnapshots < ActiveRecord::Migration[7.0]
  def change
    add_column :monthly_account_snapshots, :avg_daily_balance_enabled, :boolean, default: false
    add_column :monthly_account_snapshots, :avg_daily_balance_enabled_at, :datetime
    add_column :monthly_account_snapshots, :is_vip, :boolean, default: false

    MonthlyAccountSnapshot.where(dd_payroll: true).update_all(is_vip: true)
  end
end

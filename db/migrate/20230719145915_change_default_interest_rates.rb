class ChangeDefaultInterestRates < ActiveRecord::Migration[7.0]
  def change
    change_column :accounts, :default_interest_rate, :decimal, precision: 5, scale: 5, default: 0.0, null: false
    change_column :monthly_account_snapshots, :interest_rate, :decimal, precision: 5, scale: 5, default: 0.0, null: false
    
    MonthlyAccountSnapshot.where(month: 9, year: 2023, dd_payroll: false).update_all(interest_rate: 0.0)
    MonthlyAccountSnapshot.where(month: 10, year: 2023, dd_payroll: false).update_all(interest_rate: 0.0)
  end
end

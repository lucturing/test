class UpdateDecember2022InterestRates < ActiveRecord::Migration[6.1]
  def change
    change_column :accounts, :default_interest_rate, :decimal, null: false, default: 0.0048, precision: 5, scale: 5
    change_column :monthly_account_snapshots, :interest_rate, :decimal, null: false, default: 0.0048, precision: 5, scale: 5
  end
end

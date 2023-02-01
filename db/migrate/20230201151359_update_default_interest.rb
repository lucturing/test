class UpdateDefaultInterest < ActiveRecord::Migration[6.1]
  def up
    change_column :accounts, :default_interest_rate, :decimal, precision: 5, scale: 5, null: false, default: 0.0054
    change_column :monthly_account_snapshots, :interest_rate, :decimal, precision: 5, scale: 5, null: false, default: 0.0054
  end

  def down
    true
  end
end

class AddNewFieldsToMonthlyAccountSnapshot < ActiveRecord::Migration[6.1]
  def change
    add_column :monthly_account_snapshots, :interest_rate, :decimal, null: false, default: 0.002, precision: 5, scale: 5
    add_column :monthly_account_snapshots, :dd_payroll, :boolean
    add_column :monthly_account_snapshots, :dd_payroll_set_at, :datetime
    add_column :monthly_account_snapshots, :tier, :string
  end
end

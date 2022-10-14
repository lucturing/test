class AddInterestPayoutFieldsToMonthlyAccountSnapshots < ActiveRecord::Migration[6.1]
  def change
    add_column :monthly_account_snapshots, :interest_processed_at, :datetime
    add_column :monthly_account_snapshots, :interest_payment_status, :string
    add_column :monthly_account_snapshots, :internal_adjustment_id, :integer
    add_column :monthly_account_snapshots, :interest_payment_errors, :string
  end
end

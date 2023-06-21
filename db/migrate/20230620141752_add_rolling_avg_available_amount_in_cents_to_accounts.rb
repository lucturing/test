class AddRollingAvgAvailableAmountInCentsToAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :accounts, :rolling_avg_available_amount_in_cents, :integer
  end
end

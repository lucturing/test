class AddConsecutiveZeroBalanceDaysToAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :accounts, :consecutive_zero_balance_days, :integer, null: false, default: 0
  end
end

class AddConsecutiveOverdraftDaysToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :consecutive_overdraft_days, :integer, null: false, default: 0

    add_index :accounts, :consecutive_overdraft_days
  end
end

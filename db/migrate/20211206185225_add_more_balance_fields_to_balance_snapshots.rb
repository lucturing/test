class AddMoreBalanceFieldsToBalanceSnapshots < ActiveRecord::Migration[6.1]
  def change
    add_column :balance_snapshots, :savings_balance, :integer
    add_column :balance_snapshots, :bill_reserve_target_balance, :integer
    add_column :balance_snapshots, :bill_reserve_balance, :integer
    add_column :balance_snapshots, :available_to_spend, :integer
  end
end

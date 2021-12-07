class AddEodSourceCurrentBalanceInCentsToBalanceSnapshots < ActiveRecord::Migration[6.1]
  def change
    add_column :balance_snapshots, :eod_source_balance_in_cents, :integer
  end
end

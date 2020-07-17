class UpdateBalanceSnapshotsForNewSchema < ActiveRecord::Migration[6.0]
  def change
    drop_table :balance_snapshots
    create_table :balance_snapshots do |t|
      t.integer :available_balance
      t.integer :current_balance
      t.datetime :recorded_at
      t.integer :account_id
      t.timestamps
    end

    add_index :balance_snapshots, %i[account_id recorded_at]
  end
end

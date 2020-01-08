class CreateBalanceSnapshots < ActiveRecord::Migration[6.0]
  def change
    create_table :balance_snapshots do |t|
      t.datetime :recorded_at, null: false
      t.integer :account_id, null: false
      t.integer :balance, null: false
      t.integer :balance_without_pending, null: false

      t.timestamps
    end

    add_index :balance_snapshots, [:account_id, :recorded_at]
  end
end

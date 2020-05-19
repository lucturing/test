class CreateGoalLedgerItems < ActiveRecord::Migration[6.0]
  def change
    create_table :goal_ledger_items do |t|
      t.integer :goal_id, null: false
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.integer :debit_amount_in_cents, null: false, default: 0
      t.integer :credit_amount_in_cents, null: false, default: 0
      t.integer :ending_balance_in_cents, null: false

      t.timestamps
    end

    add_index :goal_ledger_items, :goal_id
    add_index :goal_ledger_items, [:source_id, :source_type]
  end
end

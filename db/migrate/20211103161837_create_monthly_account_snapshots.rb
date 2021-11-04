class CreateMonthlyAccountSnapshots < ActiveRecord::Migration[6.1]
  def change
    create_table :monthly_account_snapshots do |t|
      t.integer :month, null: false
      t.integer :year, null: false
      t.integer :account_id, null: false
      t.integer :starting_available_balance_in_cents
      t.integer :starting_current_balance_in_cents
      t.integer :ending_available_balance_in_cents
      t.integer :ending_current_balance_in_cents
      t.datetime :starting_recorded_at
      t.datetime :ending_recorded_at
      t.timestamps
    end

    add_index :monthly_account_snapshots, [:month, :year, :account_id], unique: true, name: 'month_snap_uniqueness'
  end
end

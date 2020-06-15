class CreateScheduledTransfers < ActiveRecord::Migration[6.0]
  def change
    create_table :scheduled_transfers do |t|
      t.string :frequency, null: false
      t.integer :amount_in_cents, null: false
      t.integer :from_id, null: false
      t.string :from_type, null: false
      t.integer :to_id, null: false
      t.string :to_type, null: false
      t.integer :day_one
      t.integer :day_two
      t.integer :month_one
      t.integer :month_two
      t.integer :creator_id, null: true
      t.datetime :deleted_at
      t.integer :deleted_by_id

      t.timestamps
    end

    add_index :scheduled_transfers, %i[from_id from_type]
    add_index :scheduled_transfers, %i[to_id to_type]
    add_index :scheduled_transfers, :frequency
  end
end

class CreateTransfers < ActiveRecord::Migration[6.0]
  def change
    create_table :transfers do |t|
      t.integer :from_id, null: false
      t.string :from_type, null: false
      t.integer :to_id, null: false
      t.string :to_type, null: false
      t.integer :amount_in_cents, null: false
      t.string :service, null: false
      t.datetime :process_at
      t.datetime :processed_at
      t.string :status, null: false, default: 'hold'

      t.timestamps
    end

    add_index :transfers, %i[from_id from_type]
    add_index :transfers, %i[to_id to_type]
    add_index :transfers, :process_at
    add_index :transfers, :processed_at
    add_index :transfers, :status
  end
end

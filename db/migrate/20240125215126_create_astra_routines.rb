class CreateAstraRoutines < ActiveRecord::Migration[7.0]
  def change
    create_table :astra_routines do |t|
      t.string :astra_id, null: false
      t.integer :transfer_id
      t.string :status, null: false
      t.string :name, null: false
      t.integer :amount_in_cents, null: false
      t.string :source_id, null: false
      t.string :destination_id, null: false
      t.string :destination_user_id, null: false
      t.datetime :start_at, null: false
      t.datetime :astra_created_at, null: false
      t.boolean :active, null: false
      t.string :payment_route, null: false
      t.string :astra_type, null: false
      t.boolean :blocked, null: false
      t.decimal :debit_fee_percent, null: false, precision: 15, scale: 2

      t.timestamps
    end

    add_index :astra_routines, :transfer_id
    add_index :astra_routines, :astra_id, unique: true
    add_index :astra_routines, :source_id
    add_index :astra_routines, :destination_id
  end
end

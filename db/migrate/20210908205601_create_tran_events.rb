class CreateTranEvents < ActiveRecord::Migration[6.1]
  def change
    create_table :tran_events do |t|
      t.integer :account_id, null: false
      t.string :trace_id
      t.date :date, null: false
      t.datetime :extended_timestamp
      t.integer :account_balance_in_cents
      t.integer :amount_in_cents, null: false
      t.string :check_number
      t.string :desc
      t.string :fingerprint
      t.string :summary, null: false
      t.string :ach_id
      t.string :book_id
      t.string :billpay_payment_id
      t.string :check_id
      t.string :external_type, null: false
      t.string :wire_id
      t.string :external_id, null: false
      t.string :type_source
      t.integer :tran_id
      t.text :related_transfer_ids, array: true, null: false, default: []
      t.timestamps
    end

    add_index :tran_events, :external_id, unique: true
    add_index :tran_events, :account_id
    add_index :tran_events, :trace_id
    add_index :tran_events, :tran_id
  end
end

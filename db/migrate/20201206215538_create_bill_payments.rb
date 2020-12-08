class CreateBillPayments < ActiveRecord::Migration[6.0]
  def change
    create_table :bill_payments do |t|
      t.integer :account_id, null: false
      t.integer :amount_in_cents, null: false
      t.integer :bill_counterparty_id, null: false
      t.string :memo
      t.integer :creator_id, null: false
      t.date :send_date, null: false
      t.datetime :processed_at
      t.string :tp_id
      t.string :tp_error
      t.string :tp_status
      t.datetime :canceled_at
      t.integer :canceler_id
      t.integer :canceler_type

      t.timestamps
    end

    add_index :bill_payments, :account_id
    add_index :bill_payments, :tp_id
    add_index :bill_payments, :tp_status
    add_index :bill_payments, :canceled_at
    add_index :bill_payments, :bill_counterparty_id
    add_index :bill_payments, %i[send_date processed_at]
  end
end

class CreateInternalAccountTrans < ActiveRecord::Migration[6.1]
  def change
    create_table :internal_account_trans do |t|
      t.integer :account_balance_in_cents
      t.integer :amount_in_cents, null: false
      t.string :check_number
      t.date :date, null: false
      t.string :desc
      t.datetime :extended_timestamp
      t.string :external_type, null: false
      t.string :fingerprint
      t.text :related_transfer_ids, array: true, null: false, default: []
      t.string :summary
      t.string :type_source
      t.integer :internal_account_id, null: false
      t.string :ach_id
      t.string :billpay_payment_id
      t.string :book_id
      t.string :check_id
      t.string :external_id, null: false
      t.string :trace_id
      t.string :wire_id

      t.timestamps
    end

    add_index :internal_account_trans, [:internal_account_id, :external_id], name: 'iat_account_and_external_lookup'
    add_index :internal_account_trans, :trace_id
    add_index :internal_account_trans, :external_id
  end
end

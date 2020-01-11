class CreateTrans < ActiveRecord::Migration[6.0]
  def change
    create_table :trans do |t|
      t.integer :account_id, null: false
      t.string :provider_id
      t.datetime :provider_timestamp
      t.string :activity_type
      t.datetime :posted_at
      t.datetime :authorized_at
      t.integer :amount_in_cents, null: false
      t.string :name, null: false
      t.string :description
      t.string :gal_source_id
      t.string :gal_trans_code
      t.integer :gal_ach_transaction_id, limit: 8
      t.integer :gal_merchant_id, limit: 8
      t.string :merchant_desc
      t.integer :gal_terminal_id, limit: 8
      t.string :external_trans_id
      t.integer :gal_original_auth_id, limit: 8
      t.integer :gal_card_id
      t.decimal :settle_amount, precision: 2
      t.integer :settle_currency_code
      t.decimal :billing_amount, precision: 2
      t.integer :billing_currency_code

      t.timestamps
    end
    add_index :trans, :account_id
    add_index :trans, :posted_at
  end
end

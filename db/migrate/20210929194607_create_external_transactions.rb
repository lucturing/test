class CreateExternalTransactions < ActiveRecord::Migration[6.1]
  def change
    create_table :external_transactions do |t|
      t.string :source_type, null: false
      t.integer :source_id, null: false
      t.string :account_id
      t.date :date, null: false
      t.integer :amount_in_cents, null: false
      t.string :iso_currency_code
      t.string :name, null: false
      t.boolean :pending, default: false, null: false
      t.string :transaction_type
      t.string :transaction_id, null: false
      t.text :categories, array: true
      t.jsonb :payment_meta
      t.jsonb :location
      t.string :payment_channel

      t.timestamps
    end

    add_index :external_transactions, :transaction_id, unique: true
    add_index :external_transactions, [:source_type, :source_id, :date], name: 'external_tx_on_source_and_date'
    add_index :external_transactions, [:source_type, :source_id, :transaction_id], name: 'external_tx_on_source_and_tx_id'
    add_index :external_transactions, :date
  end
end

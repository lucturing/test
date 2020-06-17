class ModifyAccountForRadius < ActiveRecord::Migration[6.0]
  def change
    drop_table :products
    drop_table :accounts

    create_table :accounts do |t|
      t.string :tp_id, null: false
      t.text :user_ids, array: true, null: false, default: []
      t.string :status, null: false
      t.integer :account_application_id, null: false
      t.integer :last_current_balance, null: false, default: 0
      t.integer :last_available_balance, null: false, default: 0
      t.datetime :first_transaction_at
      t.datetime :initially_funded_at
      t.integer :mask
    end
    add_index :accounts, :tp_id, unique: true
    add_index :accounts, :user_ids, using: :gin
    add_index :accounts, :account_application_id
    add_index :accounts, :first_transaction_at
  end
end

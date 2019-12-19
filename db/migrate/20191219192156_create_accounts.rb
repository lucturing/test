class CreateAccounts < ActiveRecord::Migration[6.0]
  def change
    create_table :accounts do |t|
      t.integer :user_id, null: false
      t.integer :account_application_id, null: false
      t.integer :pmt_ref_no
      t.integer :product_id, null: false
      t.integer :galileo_account_number, null: false
      t.string :cip

      t.timestamps
    end

    add_index :accounts, :user_id
    add_index :accounts, :account_application_id
    add_index :accounts, :galileo_account_number
  end
end

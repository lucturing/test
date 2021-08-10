class CreateInternalAccounts < ActiveRecord::Migration[6.1]
  def change
    create_table :internal_accounts do |t|
      t.string :bank_client, null: false
      t.string :key, null: false
      t.string :purpose
      t.string :mask
      t.boolean :active, null: false, default: true
      t.integer :last_current_balance_in_cents
      t.integer :last_available_balance_in_cents
      t.datetime :balances_updated_at

      t.timestamps
    end

    add_index :internal_accounts, :key
    add_index :internal_accounts, :bank_client
    add_index :internal_accounts, :active
  end
end

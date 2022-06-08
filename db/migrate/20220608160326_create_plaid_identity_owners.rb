class CreatePlaidIdentityOwners < ActiveRecord::Migration[6.1]
  def change
    create_table :plaid_identity_owners do |t|
      t.string :names
      t.string :emails
      t.integer :counterparty_id, null: false

      t.timestamps
    end
    remove_column :counterparties, :plaid_identity_names
    add_index :plaid_identity_owners, :counterparty_id
  end
end

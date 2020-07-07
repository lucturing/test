class AddIdentityFieldsToCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :counterparties, :plaid_identity_names, :string
    add_column :counterparties,
               :identity_passed,
               :boolean,
               null: false, default: false
    add_index :counterparties, :identity_passed
  end
end

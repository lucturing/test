class AddPlaidFieldsToCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :counterparties, :plaid_access_token, :string
    add_column :counterparties, :plaid_public_token, :string
    add_column :counterparties, :plaid_verification_status, :string
    add_column :counterparties, :plaid_account_id, :string
    add_column :counterparties, :plaid_institution_id, :string
    add_column :counterparties, :plaid_institution_name, :string

    add_index :counterparties, :plaid_access_token
    add_index :counterparties, :plaid_account_id
  end
end

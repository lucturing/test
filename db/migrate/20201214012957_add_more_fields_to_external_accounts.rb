class AddMoreFieldsToExternalAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :external_accounts, :name, :string
    add_column :external_accounts, :linked, :boolean
    add_column :external_accounts, :unlinked_first_at, :datetime
    add_column :external_accounts, :account_type, :string
    add_column :external_accounts, :mask, :string

    add_index :external_accounts, :linked
    add_index :external_accounts, :account_type
  end
end

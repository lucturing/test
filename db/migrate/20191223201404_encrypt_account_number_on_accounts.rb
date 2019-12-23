class EncryptAccountNumberOnAccounts < ActiveRecord::Migration[6.0]
  def change
    remove_column :accounts, :account_number, :string
    add_column :accounts, :account_number, :binary
    add_column :accounts, :account_number_key, :binary
    add_column :accounts, :account_number_iv, :binary
    add_column :accounts, :last_four, :integer
  end
end

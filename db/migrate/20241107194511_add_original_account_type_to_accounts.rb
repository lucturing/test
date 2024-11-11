class AddOriginalAccountTypeToAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :accounts, :original_account_type, :string
    add_column :accounts, :account_type_updated_at, :datetime
  end
end

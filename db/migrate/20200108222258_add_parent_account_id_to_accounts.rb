class AddParentAccountIdToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :primary_account_id, :integer
    add_index :accounts, :primary_account_id
  end
end

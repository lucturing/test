class MoveTierToAccounts < ActiveRecord::Migration[6.1]
  def change
    remove_column :monthly_account_snapshots, :tier
    add_column :accounts, :tier, :string

    add_index :accounts, :tier
  end
end

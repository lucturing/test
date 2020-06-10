class AddLastUpdatedAtToAccountsAgain < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :last_updated_at, :datetime
    add_index :accounts, :last_updated_at
  end
end

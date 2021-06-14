class AddAccountIdToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :account_id, :integer
    add_index :counterparties, :account_id
  end
end

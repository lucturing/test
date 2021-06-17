class AddAccountIdToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :account_id, :integer
    add_index :transfers, :account_id
  end
end

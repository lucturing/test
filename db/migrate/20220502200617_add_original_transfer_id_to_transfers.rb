class AddOriginalTransferIdToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :original_transfer_id, :integer
    add_index :transfers, :original_transfer_id, unique: true
  end
end

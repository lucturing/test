class AddScheduledTransferIdToTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :scheduled_transfer_id, :integer
    add_index :transfers, :scheduled_transfer_id
  end
end

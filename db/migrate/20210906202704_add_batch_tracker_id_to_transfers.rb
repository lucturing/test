class AddBatchTrackerIdToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :batch_tracker_id, :integer
  end
end

class RenameBatchOnBatchTrackers < ActiveRecord::Migration[6.1]
  def change
    rename_column :batch_trackers, :batch, :batch_type
    change_column :batch_trackers, :batch_type, :string, null: false
  end
end

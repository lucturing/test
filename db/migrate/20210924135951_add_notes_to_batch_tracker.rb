class AddNotesToBatchTracker < ActiveRecord::Migration[6.1]
  def change
    add_column :batch_trackers, :notes, :string
  end
end

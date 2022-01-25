class AddScopeToBatchTracker < ActiveRecord::Migration[6.1]
  def change
    add_column :batch_trackers, :scope, :string
    add_index :batch_trackers, [:schedule_date, :scope, :batch_type]
  end
end

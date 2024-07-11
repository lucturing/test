class ChangeMonitoringEnrollmentsToBePolymorphic < ActiveRecord::Migration[7.0]
  def change
    rename_column :monitoring_enrollments, :user_id, :owner_id
    add_column :monitoring_enrollments, :owner_type, :string, null: false, default: 'User'
    remove_index :monitoring_enrollments, :owner_id
    add_index :monitoring_enrollments, [:owner_id, :owner_type]
  end
end

class ChangeIndexOnMonitorEnrolls < ActiveRecord::Migration[7.0]
  def change
    remove_index :monitoring_enrollments, name: 'index_monitoring_enrollments_on_type_user_and_client'
    add_index :monitoring_enrollments, [:owner_id, :owner_type, :monitor_type, :client], unique: true, name: 'index_monitoring_enrollments_on_type_user_and_client'
  end
end

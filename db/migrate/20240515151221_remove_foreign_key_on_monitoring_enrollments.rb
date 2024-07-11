class RemoveForeignKeyOnMonitoringEnrollments < ActiveRecord::Migration[7.0]
  def change
    remove_foreign_key :monitoring_enrollments, column: :owner_id
  end
end

class ChangeRefIdOnMonitoringEnrollmentsToNullable < ActiveRecord::Migration[6.1]
  def change
    change_column_null :monitoring_enrollments, :ref_id, true
    change_column_null :monitoring_enrollments, :ref_type, true
  end
end

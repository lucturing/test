class CreateMonitoringEnrollments < ActiveRecord::Migration[6.1]
  def change
    create_table :monitoring_enrollments do |t|
      t.references :user, null: false, foreign_key: true
      t.string :client
      t.string :enrollment_id
      t.datetime :enrolled_at
      t.string :monitor_type
      t.references :ref, polymorphic: true, null: false

      t.timestamps null: false
    end

    add_index :monitoring_enrollments, [:user_id, :monitor_type, :client], unique: true, name: :index_monitoring_enrollments_on_type_user_and_client
  end
end

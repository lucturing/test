class AddFieldsToSupportFraudData < ActiveRecord::Migration[6.0]
  def change
    add_column :analytics_events, :user_id, :integer
    add_index :analytics_events, :user_id

    create_table :device_registrations do |t|
      t.integer :user_id, null: false
      t.string :name
      t.string :duuid, null: false
      t.timestamps
    end
    add_index :device_registrations, :user_id
    add_index :device_registrations, :duuid
  end
end

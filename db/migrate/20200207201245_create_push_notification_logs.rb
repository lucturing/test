class CreatePushNotificationLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :push_notification_logs do |t|
      t.jsonb :payload, null: false, default: {}
      t.jsonb :response, null: false, default: {}
      t.string :token, null: false
      t.integer :push_rollup_id
      t.jsonb :receipt

      t.timestamps
    end
  end
end

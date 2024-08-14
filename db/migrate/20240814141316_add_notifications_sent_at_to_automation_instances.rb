class AddNotificationsSentAtToAutomationInstances < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_instances, :notifications_sent_at, :datetime
    add_index :automation_instances, :notifications_sent_at
  end
end

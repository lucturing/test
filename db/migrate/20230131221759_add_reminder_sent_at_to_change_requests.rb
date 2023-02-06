class AddReminderSentAtToChangeRequests < ActiveRecord::Migration[6.1]
  def change
    add_column :info_change_requests, :reminder_sent_at, :datetime
  end
end

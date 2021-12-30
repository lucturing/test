class AddReminderSentAtToDocumentRequests < ActiveRecord::Migration[6.1]
  def change
    add_column :documentation_requests, :reminder_sent_at, :datetime
  end
end

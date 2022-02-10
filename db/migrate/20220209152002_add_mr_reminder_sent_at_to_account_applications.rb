class AddMrReminderSentAtToAccountApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications, :send_manual_review_reminders_on, :date
    add_index :account_applications, :send_manual_review_reminders_on
  end
end

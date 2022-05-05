class AddRemindersSentAtToTransfer < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :reminder_sent_at, :datetime
  end
end

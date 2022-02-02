class AddNotificationsSentAtToCheckDeposits < ActiveRecord::Migration[6.1]
  def change
    add_column :check_deposits, :notifications_sent_at, :datetime
  end
end

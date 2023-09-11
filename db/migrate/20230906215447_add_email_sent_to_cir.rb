class AddEmailSentToCir < ActiveRecord::Migration[7.0]
  def change
    add_column :card_issue_records, :notifications_sent_at, :datetime
  end
end

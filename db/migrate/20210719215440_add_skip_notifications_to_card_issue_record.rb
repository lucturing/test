class AddSkipNotificationsToCardIssueRecord < ActiveRecord::Migration[6.1]
  def change
    add_column :card_issue_records, :skip_notifications, :boolean, default: false
  end
end

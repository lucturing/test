class AddSkipMilestoneNotificationsToSubaccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :subaccounts, :skip_milestone_notifications, :boolean, default: false
  end
end

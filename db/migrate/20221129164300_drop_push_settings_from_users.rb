class DropPushSettingsFromUsers < ActiveRecord::Migration[6.1]
  def change
    remove_column :users, :push_balance_updates
    remove_column :users, :push_new_charges
    remove_column :users, :push_partner_alerts
  end
end

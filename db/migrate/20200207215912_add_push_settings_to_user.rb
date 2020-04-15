class AddPushSettingsToUser < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :push_new_charges, :boolean, null: false, default: false
    add_column :users, :push_balance_updates, :boolean, null: false, default: false
    add_column :users, :push_partner_alerts, :boolean, null: false, default: false
  end
end

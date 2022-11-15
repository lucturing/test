class AddPushNotifSettingsToTeamMembership < ActiveRecord::Migration[6.1]
  def change
    add_column :team_memberships, :push_balance_updates, :boolean, null: false, default: :false
    add_column :team_memberships, :push_new_charges, :boolean, null: false, default: :false
    add_column :team_memberships, :push_partner_alerts, :boolean, null: false, default: :false
  end
end

class ChangeTeamMembershipDefaults < ActiveRecord::Migration[6.1]
  def change
    change_column :team_memberships, :push_balance_updates, :boolean, null: false, default: true
    change_column :team_memberships, :push_new_charges, :boolean, null: false, default: true
    change_column :team_memberships, :push_partner_alerts, :boolean, null: false, default: true
  end
end

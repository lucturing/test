class BackfillPushSettings < ActiveRecord::Migration[6.1]
  def up
    TeamMembership.connection.execute(
      <<~SQL
        UPDATE team_memberships tm
        SET 
          push_balance_updates = u.push_balance_updates,
          push_new_charges = u.push_new_charges,
          push_partner_alerts = u.push_partner_alerts
        FROM users u
        WHERE tm.user_id = u.id;
      SQL
    )
  end

  def down
    TeamMembership.update_all(
      push_balance_updates: false,
      push_new_charges: false,
      push_partner_alerts: false,
    )
  end
end

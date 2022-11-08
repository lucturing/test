class BackfillTeamMembershipTimestamps < ActiveRecord::Migration[6.1]
  def up
    TeamMembership.update_all(
      <<~SQL
          created_at = t.created_at,
          updated_at = t.created_at
        FROM teams t
        WHERE team_memberships.team_id = t.id;
      SQL
    )
  end

  def down
  end
end

class RemoveDefaultFromTeamMembershipTimestamps < ActiveRecord::Migration[6.1]
  def change
    change_column_default(:team_memberships, :created_at, nil)
    change_column_default(:team_memberships, :updated_at, nil)
  end
end

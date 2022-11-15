class AddTimestampsToTeamMemberships < ActiveRecord::Migration[6.1]
  def change
    add_timestamps :team_memberships, default: Time.zone.now
  end
end

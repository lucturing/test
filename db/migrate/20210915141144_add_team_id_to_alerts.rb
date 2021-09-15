class AddTeamIdToAlerts < ActiveRecord::Migration[6.1]
  def change
    add_column :alerts, :team_id, :integer
    add_index :alerts, [:user_id, :team_id]
  end
end

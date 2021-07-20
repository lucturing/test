class AddTimestampsToTeams < ActiveRecord::Migration[6.1]
  def change
    change_table :teams do |t|
      t.timestamps null: true
    end
    Team.update_all(created_at: Time.current, updated_at: Time.current)
    change_column_null(:teams, :created_at, false)
    change_column_null(:teams, :updated_at, false)
  end
end

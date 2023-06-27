class CreateSubscriptionTeams < ActiveRecord::Migration[7.0]
  def change
    create_table :subscription_teams do |t|
      t.integer :team_id
      t.integer :subscription_id

      t.timestamps
    end
    add_index :subscription_teams, [:team_id, :subscription_id], unique: true
  end
end

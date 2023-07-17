class AddTimestampsToAccountTeams < ActiveRecord::Migration[7.0]
  def change
    add_column :account_teams, :created_at, :datetime
    add_column :account_teams, :updated_at, :datetime
  end
end

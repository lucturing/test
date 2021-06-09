class AddAccountTeams < ActiveRecord::Migration[6.1]
  def change
    create_table :account_teams do |t|
      t.string :access_level, null: false, default: 'owner'
      t.belongs_to :account, index: true, foreign_key: true
      t.belongs_to :team, index: true, foreign_key: true
    end

    add_index :account_teams, %i[account_id team_id], unique: true
  end
end

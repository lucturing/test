class AddTeamMemberships < ActiveRecord::Migration[6.1]
  def change
    create_table :team_memberships do |t|
      t.string :role, null: false
      t.belongs_to :user, index: true, foreign_key: true
      t.belongs_to :team, index: true, foreign_key: true
    end

    add_index :team_memberships, %i[user_id team_id], unique: true
  end
end

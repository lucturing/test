class AddTeams < ActiveRecord::Migration[6.1]
  def change
    create_table :teams do |t|
      t.string :name, null: false
      t.string :group_type
      t.references :creator, index: true, foreign_key: { to_table: :users }
    end
  end
end

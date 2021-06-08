class CreateUserGoals < ActiveRecord::Migration[6.1]
  def change
    create_table :user_goals do |t|
      t.references :user, index: true
      t.references :goal, index: true
      t.timestamps null: false
    end

    add_index :user_goals, %i[user_id goal_id]

    Subaccount.find_each do |goal|
      params = goal.attributes['user_ids'].map { |id| { user_id: id } }
      goal.user_goals.create(params)
    end
  end
end

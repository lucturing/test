class RemoveUserIdsFromGoal < ActiveRecord::Migration[6.1]
  def up
    remove_column :goals,
                  :user_ids,
                  :text,
                  array: true, null: false, default: []
  end

  def down
    add_column :goals, :user_ids, :text, array: true, null: false, default: []

    Subaccount.find_each do |goal|
      goal.update_column('user_ids', goal.user_goals.pluck(:user_id))
    end
  end
end

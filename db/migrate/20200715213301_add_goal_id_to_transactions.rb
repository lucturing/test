class AddGoalIdToTransactions < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :goal_id, :integer
    add_index :trans, :goal_id
  end
end

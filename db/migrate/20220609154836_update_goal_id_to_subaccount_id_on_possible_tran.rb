class UpdateGoalIdToSubaccountIdOnPossibleTran < ActiveRecord::Migration[6.1]
  def change
    rename_column :possible_trans, :goal_id, :subaccount_id
  end
end

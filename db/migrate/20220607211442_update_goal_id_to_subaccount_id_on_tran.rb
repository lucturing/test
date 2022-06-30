class UpdateGoalIdToSubaccountIdOnTran < ActiveRecord::Migration[6.1]
  def change
    rename_column :trans, :goal_id, :subaccount_id
  end
end

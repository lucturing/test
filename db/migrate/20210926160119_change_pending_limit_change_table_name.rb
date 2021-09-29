class ChangePendingLimitChangeTableName < ActiveRecord::Migration[6.1]
  def change
    rename_table :pending_limit_changes, :limit_restriction_changes
  end
end

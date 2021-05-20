class RenameDeactivatedAtToDeletedAtOnRules < ActiveRecord::Migration[6.1]
  def change
    rename_column :rules, :deactivated_at, :deleted_at
  end
end

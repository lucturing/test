class RenameObjectOnSystemLogs < ActiveRecord::Migration[7.0]
  def change
    rename_column :system_logs, :object_id, :source_id
    rename_column :system_logs, :object_type, :source_type
  end
end

class RenameConvoStatusToStatus < ActiveRecord::Migration[6.0]
  def change
    rename_column :conversations, :convo_status, :status
  end
end

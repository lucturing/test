class ReorientAdminLogs < ActiveRecord::Migration[6.0]
  def change
    remove_column :admin_logs, :controller
    add_column :admin_logs, :conversation_id, :integer
    add_index :admin_logs, :conversation_id
  end
end

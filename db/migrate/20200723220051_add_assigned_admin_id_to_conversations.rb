class AddAssignedAdminIdToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :assigned_admin_id, :integer
    add_index :conversations, :assigned_admin_id
  end
end

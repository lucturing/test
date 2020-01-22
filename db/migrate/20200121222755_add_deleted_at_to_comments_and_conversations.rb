class AddDeletedAtToCommentsAndConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :comments, :deleted_at, :datetime
    add_column :comments, :deleted_by_id, :datetime
    add_column :conversations, :deleted_at, :datetime
    add_index :comments, :deleted_at
    add_index :conversations, :deleted_at
  end
end

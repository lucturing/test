class RemoveUserIdsFromConversations < ActiveRecord::Migration[6.0]
  def change
    remove_column :conversations, :user_ids
  end
end

class AddConvoStatusToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :convo_status, :string
    add_index :conversations, :convo_status
  end
end

class AddResovledAtToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :resolved_at, :datetime
    add_index :conversations, :resolved_at
  end
end

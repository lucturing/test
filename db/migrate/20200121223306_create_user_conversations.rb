class CreateUserConversations < ActiveRecord::Migration[6.0]
  def change
    create_table :user_conversations do |t|
      t.integer :conversation_id
      t.integer :user_id
      t.datetime :deleted_at

      t.timestamps
    end

    add_index :user_conversations, :conversation_id
    add_index :user_conversations, :user_id
  end
end

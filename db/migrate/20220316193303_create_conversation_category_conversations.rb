class CreateConversationCategoryConversations < ActiveRecord::Migration[6.1]
  def change
    create_table :conversation_category_conversations do |t|
      t.integer :conversation_id
      t.integer :conversation_category_id

      t.timestamps
    end
  end
end

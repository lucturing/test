class CreateConversations < ActiveRecord::Migration[6.0]
  def change
    create_table :conversations do |t|
      t.text :user_ids, array: true, default: [], null: false
      t.string :source_type
      t.integer :source_id
      t.boolean :chat_enabled, null: false, default: false

      t.timestamps
    end
    add_index :conversations, :user_ids, using: :gin
    add_index :conversations, [:source_type, :source_id]
    add_index :conversations, :chat_enabled
  end
end

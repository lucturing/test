class AddCodeToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :code, :string, default: 'general'
    add_index :conversations, :code
  end
end

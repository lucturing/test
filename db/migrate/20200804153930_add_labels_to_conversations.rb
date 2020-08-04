class AddLabelsToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :label, :string
    add_column :conversations, :sublabel, :string
    add_index :conversations, :label
  end
end

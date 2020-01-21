class RenameMemosToComments < ActiveRecord::Migration[6.0]
  def change
    rename_table :memos, :comments
    add_column :comments, :conversation_id, :integer
    add_index :comments, :conversation_id
  end
end

class ChangeRelationshipsIndexToGin < ActiveRecord::Migration[6.1]
  def change
    remove_index :relationships, :user_ids
    add_column :relationships, :gin_user_ids, :text, array: true, default: []
    add_index :relationships, :gin_user_ids, using: :gin
  end
end

class MigrateCommentCreatorToPolymorphic < ActiveRecord::Migration[6.0]
  def change
    add_column :comments, :creator_type, :string
    remove_index :comments, :creator_id
    add_index :comments, %i[creator_type creator_id]
  end
end

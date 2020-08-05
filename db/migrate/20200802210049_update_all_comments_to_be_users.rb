class UpdateAllCommentsToBeUsers < ActiveRecord::Migration[6.0]
  def change
    Comment.update_all(creator_type: 'User')
    change_column :comments, :creator_type, :string, null: false
  end
end

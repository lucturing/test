class MakePfmUserIdIndexUniqueOnUsers < ActiveRecord::Migration[6.1]
  def change
    remove_index :users, :pfm_user_id
    add_index :users, :pfm_user_id, unique: true
  end
end

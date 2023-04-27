class AllowNullPfmUserIdOnUsers < ActiveRecord::Migration[6.1]
  def change
    change_column :users, :pfm_user_id, :integer, null: true
  end
end

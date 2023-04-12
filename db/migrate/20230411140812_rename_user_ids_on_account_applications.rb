class RenameUserIdsOnAccountApplications < ActiveRecord::Migration[6.1]
  def change
    rename_column :account_applications, :user_ids, :deprecated_user_ids
  end
end

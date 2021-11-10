class AddFolderIdToDocRequest < ActiveRecord::Migration[6.1]
  def change
    add_column :documentation_requests, :folder_id, :string
  end
end

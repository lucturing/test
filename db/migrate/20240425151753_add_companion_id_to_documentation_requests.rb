class AddCompanionIdToDocumentationRequests < ActiveRecord::Migration[7.0]
  def change
    add_column :documentation_requests, :companion_id, :integer
    add_index :documentation_requests, :companion_id
  end
end

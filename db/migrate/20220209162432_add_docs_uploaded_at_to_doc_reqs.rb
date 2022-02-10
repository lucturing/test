class AddDocsUploadedAtToDocReqs < ActiveRecord::Migration[6.1]
  def change
    add_column :documentation_requests, :docs_uploaded_at, :datetime
  end
end

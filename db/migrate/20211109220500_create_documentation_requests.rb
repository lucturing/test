class CreateDocumentationRequests < ActiveRecord::Migration[6.1]
  def change
    create_table :documentation_requests do |t|
      t.references :user, index: true, null: false
      t.references :source, polymorphic: true
      t.string :file_request_link
      t.text :requested_documents, array: true, default: []
      t.string :internal_note
      t.datetime :sent_at
      t.datetime :completed_at

      t.timestamps
    end
  end
end

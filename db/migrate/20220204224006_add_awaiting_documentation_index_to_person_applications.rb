class AddAwaitingDocumentationIndexToPersonApplications < ActiveRecord::Migration[6.1]
  def change
    add_index :person_applications, :awaiting_documentation
  end
end

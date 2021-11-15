class AddAwaitingDocumentationToPersonApp < ActiveRecord::Migration[6.1]
  def change
    add_column :person_applications, :awaiting_documentation, :boolean, default: false
  end
end

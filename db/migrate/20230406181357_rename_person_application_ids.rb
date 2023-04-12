class RenamePersonApplicationIds < ActiveRecord::Migration[6.1]
  def change
    rename_column :account_applications, :person_application_ids, :deprecated_person_application_ids
  end
end

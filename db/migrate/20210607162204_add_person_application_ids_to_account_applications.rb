class AddPersonApplicationIdsToAccountApplications < ActiveRecord::Migration[
  6.1
]
  def change
    add_column :account_applications,
               :person_application_ids,
               :text,
               array: true
    add_index :account_applications, :person_application_ids, using: :gin
  end
end

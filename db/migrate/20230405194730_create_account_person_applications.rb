class CreateAccountPersonApplications < ActiveRecord::Migration[6.1]
  def change
    create_table :account_person_applications do |t|
      t.integer :person_application_id, null: false
      t.integer :account_application_id, null: false

      t.timestamps
    end
    add_index :account_person_applications, :person_application_id
    add_index :account_person_applications, :account_application_id
    add_index :account_person_applications, [:account_application_id, :person_application_id], unique: true, name: 'unique_person_for_application'
  end
end

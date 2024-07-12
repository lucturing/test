class AddUserTypeToPersonApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :person_applications, :user_type, :string, null: false, default: 'User'
    remove_index :person_applications, :user_id
    add_index :person_applications, [:user_id, :user_type]
  end
end

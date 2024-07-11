class AddIdentityIdToPersonApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :person_applications, :identity_id, :string
    add_index :person_applications, :identity_id
  end
end

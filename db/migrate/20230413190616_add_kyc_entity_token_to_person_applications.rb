class AddKycEntityTokenToPersonApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :person_applications, :kyc_entity_token, :string
    add_index :person_applications, :kyc_entity_token
  end
end

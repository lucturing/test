class AddKycFieldsToPersonApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :person_applications, :kyc_model, :string, null: false, default: 'tp_alloy'
    add_column :person_applications, :kyc_status, :string
    add_column :person_applications, :initial_kyc_status, :string
    add_column :person_applications, :invalidated_at, :datetime
    add_column :person_applications, :kyced_at, :datetime
    add_column :person_applications, :evaluation_id, :string
    add_index :person_applications, :kyc_status
    add_index :person_applications, :evaluation_id, unique: true
  end
end

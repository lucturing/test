class RemoveUnneededFieldsFromPersonApplications < ActiveRecord::Migration[6.1]
  def change
    remove_column :account_applications, :response_status_code
    remove_column :account_applications, :response
    remove_column :account_applications, :response_timestamp
    remove_column :account_applications, :kyc_status
  end
end

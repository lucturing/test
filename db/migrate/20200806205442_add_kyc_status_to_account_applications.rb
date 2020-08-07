class AddKycStatusToAccountApplications < ActiveRecord::Migration[6.0]
  def change
    add_column :account_applications, :kyc_status, :string
  end
end

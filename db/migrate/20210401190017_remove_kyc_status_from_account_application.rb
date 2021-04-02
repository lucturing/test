class RemoveKycStatusFromAccountApplication < ActiveRecord::Migration[6.1]
  def change
    remove_column :account_applications, :kyc_status, :string
  end
end

class AddKycStatusToAccountApplication < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications,
               :kyc_status,
               :jsonb,
               null: false, default: {}
  end
end

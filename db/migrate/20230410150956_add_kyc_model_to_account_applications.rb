class AddKycModelToAccountApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications, :kyc_model, :string, null: false, default: 'tp_alloy'
  end
end

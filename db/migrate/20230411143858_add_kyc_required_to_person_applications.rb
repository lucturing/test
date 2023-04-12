class AddKycRequiredToPersonApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :person_applications, :kyc_required, :boolean, default: true
  end
end

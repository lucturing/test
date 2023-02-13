class AddDeniedAtToUserType < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :kyc_application_denied_at, :datetime
  end
end

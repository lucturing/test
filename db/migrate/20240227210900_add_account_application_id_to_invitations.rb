class AddAccountApplicationIdToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :account_application_id, :integer
  end
end

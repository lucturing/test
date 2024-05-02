class AddExistingUserIdToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :existing_user_id, :integer
    add_index :invitations, :existing_user_id
  end
end

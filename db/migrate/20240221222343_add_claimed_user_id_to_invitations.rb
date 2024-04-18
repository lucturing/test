class AddClaimedUserIdToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :claimed_user_id, :integer
    add_index :invitations, :claimed_user_id
  end
end

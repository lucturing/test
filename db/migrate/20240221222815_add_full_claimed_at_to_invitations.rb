class AddFullClaimedAtToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :full_claimed_at, :datetime
  end
end

class AddExpiresAtToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :expires_at, :datetime
    add_index :invitations, :expires_at
  end
end

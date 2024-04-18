class AddDeclinedAtToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :declined_at, :datetime
  end
end

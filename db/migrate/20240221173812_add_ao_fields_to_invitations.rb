class AddAoFieldsToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :expired_at, :datetime
    add_column :invitations, :claim_started_at, :datetime

    add_index :invitations, :expired_at
  end
end

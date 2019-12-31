class AddClaimTokenToInvitation < ActiveRecord::Migration[6.0]
  def change
    Invitation.destroy_all
    add_column :invitations, :claim_token, :string, null: false
    add_index :invitations, :claim_token, unique: true
  end
end

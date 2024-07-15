class MakeInvitationClaimerPolymorphic < ActiveRecord::Migration[7.0]
  def change
    rename_column :invitations, :claimed_user_id, :claimer_id
    add_column :invitations, :claimer_type, :string, default: 'User'
  end
end

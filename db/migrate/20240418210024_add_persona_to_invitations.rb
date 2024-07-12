class AddPersonaToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :persona, :string, default: 'partner'
  end
end

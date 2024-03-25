class AddSubtypeToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :subtype, :string
  end
end

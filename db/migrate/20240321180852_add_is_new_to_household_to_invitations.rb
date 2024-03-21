class AddIsNewToHouseholdToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :is_new_to_household, :boolean, default: true
  end
end

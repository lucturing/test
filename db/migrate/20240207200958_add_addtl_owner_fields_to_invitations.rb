class AddAddtlOwnerFieldsToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :first_name, :string
    add_column :invitations, :last_name, :string
    add_column :invitations, :account_id, :integer
    add_column :invitations, :invitation_type, :string, null: false, default: 'new_account'

    add_index :invitations, :account_id
  end
end

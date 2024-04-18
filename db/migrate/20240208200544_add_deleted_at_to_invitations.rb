class AddDeletedAtToInvitations < ActiveRecord::Migration[7.0]
  def change
    add_column :invitations, :deleted_at, :datetime
    add_index :invitations, :deleted_at

    add_column :invitations, :deleter_type, :string
    add_column :invitations, :deleter_id, :bigint
  end
end

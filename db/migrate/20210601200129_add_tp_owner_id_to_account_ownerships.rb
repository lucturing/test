class AddTpOwnerIdToAccountOwnerships < ActiveRecord::Migration[6.1]
  def change
    add_column :account_ownerships, :tp_owner_id, :string
    add_index :account_ownerships, :tp_owner_id
  end
end

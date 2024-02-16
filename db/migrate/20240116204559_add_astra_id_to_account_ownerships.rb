class AddAstraIdToAccountOwnerships < ActiveRecord::Migration[7.0]
  def change
    add_column :account_ownerships, :astra_id, :string
    add_index :account_ownerships, :astra_id
  end
end

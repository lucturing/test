class AddGlobalIdToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :cached_global_id, :string
    add_index :users, :cached_global_id
  end
end

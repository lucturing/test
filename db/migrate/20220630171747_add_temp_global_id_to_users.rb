class AddTempGlobalIdToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :temp_global_id, :string
  end
end

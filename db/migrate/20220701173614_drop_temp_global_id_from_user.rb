class DropTempGlobalIdFromUser < ActiveRecord::Migration[6.1]
  def change
    remove_column :users, :temp_global_id
  end
end

class AddRolesToAdmin < ActiveRecord::Migration[6.0]
  def change
    add_column :admins, :roles, :text, array: true, default: []
  end
end

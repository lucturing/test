class AddIsCabToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :is_cab, :boolean, null: false, default: false
  end
end

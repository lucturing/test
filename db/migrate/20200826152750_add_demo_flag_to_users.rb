class AddDemoFlagToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :demo, :boolean, null: false, default: false
  end
end

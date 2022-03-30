class AddTempEmailToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :temp_email, :string
    add_index :users, :temp_email
  end
end

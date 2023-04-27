class AddIdentityInfoToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :email, :string
    add_column :users, :first_name, :string
    add_column :users, :last_name, :string
    add_column :users, :identity_id, :string
    add_column :users, :phone_number, :string

    add_index :users, :email, unique: true
    add_index :users, :identity_id, unique: true
  end
end

class AddVerifiedToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :verification_code, :integer
    add_column :users, :verified_at, :datetime
    add_index :users, [:verified_at]
  end
end

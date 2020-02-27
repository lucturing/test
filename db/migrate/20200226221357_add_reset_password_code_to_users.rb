class AddResetPasswordCodeToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :reset_password_code, :integer
  end
end

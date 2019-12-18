class AddResetPasswordTokenToAdmins < ActiveRecord::Migration[6.0]
  def change
    add_column :admins, :reset_password_token, :string
    add_index :admins, :reset_password_token
    add_column :admins, :reset_password_sent_at, :string
  end
end

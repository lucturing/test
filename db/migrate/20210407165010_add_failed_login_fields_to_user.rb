class AddFailedLoginFieldsToUser < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :failed_login_count, :integer, default: 0
    add_column :users, :first_recent_failed_login_at, :datetime
    add_column :users, :login_locked_at, :datetime
  end
end

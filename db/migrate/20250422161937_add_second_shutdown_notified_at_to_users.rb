class AddSecondShutdownNotifiedAtToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :second_shutdown_notified_at, :datetime
  end
end

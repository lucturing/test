class AddShutdownNotifiedAtToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :shutdown_notified_at, :datetime
    add_column :users, :shutdown_notifier_type, :string
  end
end

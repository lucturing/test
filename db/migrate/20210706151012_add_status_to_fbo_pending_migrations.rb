class AddStatusToFboPendingMigrations < ActiveRecord::Migration[6.1]
  def change
    add_column :fbo_pending_migrations, :status, :string
  end
end

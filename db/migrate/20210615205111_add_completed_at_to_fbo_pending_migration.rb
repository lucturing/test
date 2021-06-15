class AddCompletedAtToFboPendingMigration < ActiveRecord::Migration[6.1]
  def change
    add_column :fbo_pending_migrations, :completed_at, :datetime
  end
end

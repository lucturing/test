class AddAccountIdToFboPendingMigration < ActiveRecord::Migration[6.1]
  def change
    add_column :fbo_pending_migrations, :account_id, :integer
  end
end

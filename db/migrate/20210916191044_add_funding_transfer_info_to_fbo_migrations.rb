class AddFundingTransferInfoToFboMigrations < ActiveRecord::Migration[6.1]
  def change
    add_column :fbo_pending_migrations, :funding_transfer_id, :integer
    add_column :fbo_pending_migrations, :funding_transfer_initiated, :boolean, default: false
    add_column :fbo_pending_migrations, :funding_transfer_completed, :boolean, default: false
  end
end

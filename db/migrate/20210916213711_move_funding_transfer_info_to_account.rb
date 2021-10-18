class MoveFundingTransferInfoToAccount < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :funding_transfer_id, :integer
    add_column :accounts, :funding_transfer_completed, :boolean, default: false

    remove_column :fbo_pending_migrations, :funding_transfer_id, :integer
    remove_column :fbo_pending_migrations, :funding_transfer_initiated, :boolean, default: false
    remove_column :fbo_pending_migrations, :funding_transfer_completed, :boolean, default: false
  end
end

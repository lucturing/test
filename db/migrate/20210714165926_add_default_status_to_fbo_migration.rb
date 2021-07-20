class AddDefaultStatusToFboMigration < ActiveRecord::Migration[6.1]
  def change
    FboPendingMigration.where(status: nil).update_all(status: 'unstarted')
    change_column_null :fbo_pending_migrations, :status, false
    change_column_default :fbo_pending_migrations, :status, from: nil, to: 'unstarted'
  end
end

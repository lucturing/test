class RemoveChargedPostedTimestampsFromTxes < ActiveRecord::Migration[6.1]
  def change
    remove_column :trans, :charged_at
    remove_column :trans, :posted_at
    add_column :trans, :status_timeline, :jsonb, null: false, default: []
  end
end

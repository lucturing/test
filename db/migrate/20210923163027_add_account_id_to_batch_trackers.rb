class AddAccountIdToBatchTrackers < ActiveRecord::Migration[6.1]
  def change
    add_column :batch_trackers, :account_id, :integer
    add_index :batch_trackers, :account_id
  end
end

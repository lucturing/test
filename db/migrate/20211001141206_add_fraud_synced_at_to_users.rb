class AddFraudSyncedAtToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :fraud_synced_at, :datetime
    add_index :users, :fraud_synced_at
  end
end

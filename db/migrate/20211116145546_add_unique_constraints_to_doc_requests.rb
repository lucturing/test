class AddUniqueConstraintsToDocRequests < ActiveRecord::Migration[6.1]
  def change
    remove_index :documentation_requests, [:source_type, :source_id]
    add_index :documentation_requests, [:source_type, :source_id], unique: true
    add_column :kyc_data, :processed_at, :datetime
  end
end

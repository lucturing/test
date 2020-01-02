class AddPendingRelationshipStatusToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :pending_relationship_status, :string
  end
end

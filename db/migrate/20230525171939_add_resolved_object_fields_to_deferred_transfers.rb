class AddResolvedObjectFieldsToDeferredTransfers < ActiveRecord::Migration[7.0]
  def change
    add_column :deferred_transfers, :resolved_object_type, :string
    add_column :deferred_transfers, :resolved_object_id, :integer
    add_index :deferred_transfers, [:resolved_object_type, :resolved_object_id], name: 'deferred_resolved_object'
  end
end

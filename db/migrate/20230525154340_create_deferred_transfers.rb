class CreateDeferredTransfers < ActiveRecord::Migration[7.0]
  def change
    create_table :deferred_transfers do |t|
      t.integer :from_id, null: false
      t.string :from_type, null: false
      t.integer :amount_in_cents, null: false
      t.integer :trigger_object_id, null: false
      t.string :trigger_object_type, null: false
      t.string :trigger, null: false
      t.datetime :processed_at
      t.string :status, null: false, default: 'pending'
      t.string :error_message
      t.datetime :expired_at
      t.integer :creator_id, null: false
      t.string :creator_type, null: false

      t.timestamps
    end

    add_index :deferred_transfers, [:from_id, :from_type]
    add_index :deferred_transfers, [:trigger_object_id, :trigger_object_type], name: 'deferred_trigger_obj'
  end
end

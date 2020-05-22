class CreateNetworkTransfers < ActiveRecord::Migration[6.0]
  def change
    create_table :network_transfers do |t|
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.integer :target_id, null: false
      t.string :target_type, null: false
      t.integer :initiator_id, null: false
      t.string :initiator_type, null: false
      t.integer :amount_in_cents, null: false
      t.string :status, null: false, default: 'pending'

      t.timestamps
    end

    add_index :network_transfers, [:source_id, :source_type]
    add_index :network_transfers, [:target_id, :target_type]
    add_index :network_transfers, [:initiator_id, :initiator_type]
    add_index :network_transfers, :status
  end
end

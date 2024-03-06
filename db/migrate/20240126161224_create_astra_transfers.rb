class CreateAstraTransfers < ActiveRecord::Migration[7.0]
  def change
    create_table :astra_transfers do |t|
      t.string :astra_id, null: false
      t.string :routine_type
      t.string :routine_name
      t.string :routine_id
      t.integer :astra_routine_id
      t.string :client_correlation_id
      t.string :astra_source_id, null: false
      t.string :astra_destination_id, null: false
      t.string :astra_destination_user_id, null: false
      t.integer :amount_in_cents, null: false
      t.string :payment_type, null: false
      t.datetime :initiated_at
      t.datetime :astra_updated_at
      t.datetime :estimated_clearing_date
      t.string :astra_settlement_reason
      t.string :failure_reason
      t.string :status, null: false

      t.timestamps
    end

    add_index :astra_transfers, :astra_id, unique: true
    add_index :astra_transfers, :astra_routine_id
  end
end

class CreateTraceIds < ActiveRecord::Migration[7.0]
  def change
    create_table :traces do |t|
      t.string :trace_id, null: false, index: { unique: true }
      t.boolean :atm_transaction, null: false, default: false, index: true
      t.boolean :card_present, null: false, default: false, index: true
      t.datetime :clearance_processed_at
      t.boolean :decline, null: false, default: false, index: true
      t.boolean :fee_applies, null: false, default: false, index: true
      t.datetime :fee_processed_at, index: true
      t.boolean :foreign_transaction, null: false, default: false, index: true
      t.boolean :out_of_network_atm, null: false, default: false, index: true

      t.references :source, polymorphic: true, null: true, index: true

      t.timestamps
    end
  end
end

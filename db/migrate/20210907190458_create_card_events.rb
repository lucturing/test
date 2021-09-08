class CreateCardEvents < ActiveRecord::Migration[6.1]
  def change
    create_table :card_events do |t|
      t.integer :merchant_id, null: false, limit: 8
      t.string :external_id, null: false
      t.string :trace_id
      t.string :external_card_id, null: false
      t.integer :card_id, null: false, limit: 8
      t.integer :amount_in_cents, null: false
      t.string :message_type, null: false
      t.string :currency
      t.string :status, null: false
      t.string :network
      t.string :processor
      t.string :external_bank_id
      t.string :external_org_id
      t.datetime :external_created_at
      t.datetime :external_updated_at

      t.timestamps
    end

    add_index :card_events, :card_id
    add_index :card_events, :merchant_id
    add_index :card_events, :external_id, unique: true
    add_index :card_events, :trace_id
  end
end

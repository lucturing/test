class CreateRecurringItemStreams < ActiveRecord::Migration[6.1]
  def change
    create_table :recurring_item_streams do |t|
      t.string :source_type, null: false
      t.integer :source_id, null: false
      t.string :account_id
      t.string :stream_id, null: false
      t.text :category, array: true, default: [], null: false
      t.integer :category_id
      t.string :description, null: false
      t.string :merchant_name, null: false
      t.date :first_date
      t.date :last_date
      t.string :frequency
      t.text :transaction_ids, array: true, default: [], null: false
      t.integer :average_amount_in_cents
      t.integer :last_amount_in_cents
      t.boolean :is_active, null: false, default: true
      t.string :status
      t.string :personal_finance_primary_category
      t.string :personal_finance_detailed_category

      t.timestamps
    end
    add_index :recurring_item_streams, :stream_id, unique: true
    add_index :recurring_item_streams, [:source_type, :source_id]
  end
end

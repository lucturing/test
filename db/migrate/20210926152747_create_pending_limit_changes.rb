class CreatePendingLimitChanges < ActiveRecord::Migration[6.1]
  def change
    create_table :pending_limit_changes do |t|
      t.integer :limit_restriction_id, limit: 8
      t.integer :amount_in_cents
      t.date :process_on
      t.datetime :processed_at
      t.string :notes
      t.string :creator_type
      t.integer :creator_id

      t.timestamps
    end
    add_index :pending_limit_changes, :process_on
    add_index :pending_limit_changes, :processed_at
    add_index :pending_limit_changes, [:limit_restriction_id, :processed_at], name: 'by_lre_and_processed_at'
  end
end

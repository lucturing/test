class CreateInternalAdjustments < ActiveRecord::Migration[6.1]
  def change
    create_table :internal_adjustments do |t|
      t.string :creator_type, null: false
      t.integer :creator_id, null: false
      t.string :from_type, null: false
      t.integer :from_id, null: false
      t.string :to_type, null: false
      t.integer :to_id, null: false
      t.string :code, null: false
      t.integer :amount_in_cents, null: false
      t.string :source_type
      t.integer :source_id
      t.string :idempotency_key, null: false
      t.timestamps
    end

    add_index :internal_adjustments, [:creator_type, :creator_id]
    add_index :internal_adjustments, [:from_type, :from_id]
    add_index :internal_adjustments, [:to_type, :to_id]
    add_index :internal_adjustments, [:source_type, :source_id]
    add_index :internal_adjustments, :code
    add_index :internal_adjustments, :idempotency_key, unique: true

    add_column :transfers, :source_type, :string
    add_column :transfers, :source_id, :integer
    add_index :transfers, [:source_type, :source_id]
  end
end

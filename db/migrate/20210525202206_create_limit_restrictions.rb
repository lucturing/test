class CreateLimitRestrictions < ActiveRecord::Migration[6.1]
  def change
    create_table :limit_restrictions do |t|
      t.string :limited_object_type, null: false
      t.integer :limited_object_id, null: false
      t.string :limit_type, null: false
      t.integer :amount_in_cents, null: false
      t.string :period, null: false
      t.datetime :activate_at, null: false
      t.datetime :activated_at, null: false
      t.datetime :decactivate_at, null: false
      t.datetime :decactivated_at, null: false
      t.string :creator_type, null: false
      t.integer :creator_id, null: false
      t.string :creator_notes, null: false

      t.timestamps
    end
    add_index :limit_restrictions, :limited_object_type
    add_index :limit_restrictions, :limited_object_id
    add_index :limit_restrictions, :limit_type
    add_index :limit_restrictions, :period
    add_index :limit_restrictions, :activate_at
    add_index :limit_restrictions, :activated_at
    add_index :limit_restrictions, :decactivate_at
    add_index :limit_restrictions, :decactivated_at
  end
end

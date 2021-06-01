class CreateLimitRestrictions < ActiveRecord::Migration[6.1]
  def change
    create_table :limit_restrictions do |t|
      t.string :limited_object_type, null: false
      t.integer :limited_object_id, null: false
      t.string :limit_type, null: false
      t.integer :amount_in_cents, null: false
      t.string :period, null: false
      t.date :activate_on, null: false
      t.datetime :activated_at
      t.date :deactivate_on
      t.datetime :deactivated_at
      t.string :creator_type, null: false
      t.integer :creator_id, null: false
      t.string :creator_notes, null: false

      t.timestamps
    end
    add_index :limit_restrictions,
              %i[limited_object_type limited_object_id limit_type],
              name: 'limit_restrictions_type_lookup'
    add_index :limit_restrictions, %i[activated_at deactivated_at]

    add_index :limit_restrictions, :limit_type
    add_index :limit_restrictions, :period
    add_index :limit_restrictions, :activate_on
    add_index :limit_restrictions, :activated_at
    add_index :limit_restrictions, :deactivate_on
    add_index :limit_restrictions, :deactivated_at
  end
end

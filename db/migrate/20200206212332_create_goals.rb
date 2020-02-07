class CreateGoals < ActiveRecord::Migration[6.0]
  def change
    create_table :goals do |t|
      t.string :goal_type, null: false
      t.string :nickname, null: false
      t.integer :target_amount_in_cents, default: 0, null: false
      t.date :target_date, null: false
      t.integer :creator_id, null: false
      t.text :user_ids, array: true, default: [], null: false
      t.datetime :archived_at
      t.integer :archiver_id
      t.boolean :autosave, null: false, default: false
      t.integer :auto_amount_in_cents, null: false, default: 0
      t.string :auto_frequency
      t.integer :auto_day_one
      t.integer :auto_day_two
      t.date :auto_start_date
      t.integer :auto_source_id
      t.string :auto_source_type

      t.timestamps
    end

    add_index :goals, :target_date
    add_index :goals, :user_ids, using: :gin
    add_index :goals, [:autosave, :auto_day_one, :auto_day_two]
    add_index :goals, :auto_start_date
  end
end

class CreateObjectMigrations < ActiveRecord::Migration[6.1]
  def change
    create_table :object_migrations do |t|
      t.integer :to_id, null: :false
      t.string :to_type, null: :false
      t.integer :from_id, null: :false
      t.string :from_type, null: :false
      t.datetime :started_at
      t.datetime :completed_at

      t.timestamps
    end
  end
end

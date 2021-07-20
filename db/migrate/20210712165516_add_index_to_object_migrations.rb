class AddIndexToObjectMigrations < ActiveRecord::Migration[6.1]
  def change
    add_index :object_migrations, [:from_id, :from_type], unique: true
    add_index :object_migrations, [:to_id, :to_type], unique: true
  end
end

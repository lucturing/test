class CreateAssets < ActiveRecord::Migration[6.1]
  def change
    create_table :assets do |t|
      t.string :key
      t.string :format
      t.integer :parent_id
      t.string :parent_type
      t.integer :creator_id
      t.string :creator_type
      t.datetime :deleted_at
      t.integer :deleted_by_id
      t.string :deleted_by_type

      t.timestamps
    end
  end
end

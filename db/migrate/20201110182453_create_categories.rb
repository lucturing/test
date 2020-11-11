class CreateCategories < ActiveRecord::Migration[6.0]
  def change
    create_table :categories do |t|
      t.string :name, null: false
      t.string :hashtag, null: false
      t.string :grouping, null: false, default: 'spend'
      t.boolean :custom, null: false, default: false
      t.integer :relationship_id, null: false
      t.timestamps
    end

    add_index :categories, :custom
    add_index :categories, :relationship_id
    add_index :categories, :grouping
    add_index :categories, :name
    add_index :categories, %i[name relationship_id], unique: true
  end
end

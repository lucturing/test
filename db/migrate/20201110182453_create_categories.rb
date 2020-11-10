class CreateCategories < ActiveRecord::Migration[6.0]
  def change
    create_table :categories do |t|
      t.string :name, null: false
      t.string :hashtag, null: false
      t.boolean :custom, null: false, default: false
      t.string :grouping, null: false, default: 'spend'
      t.timestamps
    end
    add_index :categories, :name, unique: true
    add_index :categories, :hashtag, unique: true
    add_index :categories, :grouping
    add_index :categories, :custom
  end
end

class CreateUserCategories < ActiveRecord::Migration[6.0]
  def change
    create_table :user_categories do |t|
      t.integer :user_id, null: false
      t.integer :category_id, null: false

      t.timestamps
    end

    add_index :user_categories, %i[user_id category_id], unique: true
  end
end

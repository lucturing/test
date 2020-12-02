class CreateCategoryTrackings < ActiveRecord::Migration[6.0]
  def change
    create_table :category_trackings do |t|
      t.integer :category_id, null: false
      t.string :scope, null: false
      t.integer :amount_in_cents, null: false, default: 0
      t.integer :creator_id, null: false
      t.integer :last_editor_id, null: false

      t.timestamps
    end

    add_index :category_trackings, %i[category_id scope], unique: true
  end
end

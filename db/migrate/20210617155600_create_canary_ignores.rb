class CreateCanaryIgnores < ActiveRecord::Migration[6.1]
  def change
    create_table :canary_ignores do |t|
      t.integer :reviewer_id, null: false
      t.string :reviewer_type, null: false
      t.string :object_type, null: false
      t.integer :object_id, null: false
      t.string :reason

      t.timestamps
    end

    add_index :canary_ignores, %i[reviewer_id reviewer_type]
    add_index :canary_ignores, %i[object_type object_id]
  end
end

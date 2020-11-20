class CreateNotes < ActiveRecord::Migration[6.0]
  def change
    create_table :notes do |t|
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.string :body, null: false
      t.integer :creator_id, null: false
      t.string :creator_type, null: false

      t.timestamps
    end

    add_index :notes, %i[source_id source_type]
  end
end

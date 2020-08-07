class CreateAdminNotes < ActiveRecord::Migration[6.0]
  def change
    create_table :admin_notes do |t|
      t.integer :creator_id, null: false
      t.string :creator_type, null: false
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.text :body, null: false

      t.timestamps
    end

    add_index :admin_notes, %i[creator_id creator_type]
    add_index :admin_notes, %i[source_id source_type]
  end
end

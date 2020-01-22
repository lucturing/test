class CreateMemos < ActiveRecord::Migration[6.0]
  def change
    create_table :memos do |t|
      t.string :body, null: false
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.integer :creator_id, null: false

      t.timestamps
    end

    add_index :memos, [:source_type, :source_id]
    add_index :memos, :creator_id
  end
end

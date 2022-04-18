class CreateContentBlocks < ActiveRecord::Migration[6.1]
  def change
    create_table :content_blocks do |t|
      t.string :key, null: false
      t.string :content_type, null: false, default: 'markdown'
      t.text :content, null: false

      t.timestamps
    end
    add_index :content_blocks, :key, unique: true
  end
end

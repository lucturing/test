class CreateContentUpdates < ActiveRecord::Migration[6.0]
  def change
    create_table :content_updates do |t|
      t.string :title, null: false
      t.string :body, null: false
      t.integer :creator_id, null: false
      t.integer :app_version

      t.timestamps
    end

    add_index :content_updates, :app_version
  end
end

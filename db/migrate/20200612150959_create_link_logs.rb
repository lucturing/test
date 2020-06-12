class CreateLinkLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :link_logs do |t|
      t.integer :user_id, null: false
      t.jsonb :data, null: false
      t.string :source, null: false

      t.timestamps
    end
    add_index :link_logs, :user_id
  end
end

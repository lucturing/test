class CreatePushEvents < ActiveRecord::Migration[6.0]
  def change
    create_table :push_events do |t|
      t.integer :user_id
      t.string :event
      t.string :title
      t.string :body
      t.integer :push_rollup_id
      t.jsonb :meta, null: false, default: {}
      t.timestamps
    end

    add_index :push_events, :user_id
    add_index :push_events, :event
    add_index :push_events, :push_rollup_id
  end
end

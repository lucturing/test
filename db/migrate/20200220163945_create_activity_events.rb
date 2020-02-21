class CreateActivityEvents < ActiveRecord::Migration[6.0]
  def change
    create_table :activity_events do |t|
      t.string :event, null: false
      t.integer :user_id
      t.jsonb :meta, null: false, default: {}
      t.datetime :processed_at
      t.timestamps
    end

    add_index :activity_events, :event
    add_index :activity_events, :user_id
    add_index :activity_events, :processed_at
  end
end

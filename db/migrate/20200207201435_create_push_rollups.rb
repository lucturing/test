class CreatePushRollups < ActiveRecord::Migration[6.0]
  def change
    create_table :push_rollups do |t|
      t.integer :user_id, null: false
      t.string :event, null: false
      t.string :delivered_title
      t.string :delivered_body
      t.jsonb :delivered_meta, null: false, default: {}
      t.datetime :enqueued_at
      t.datetime :delivered_at
      t.string :status, null: false, default: 'pending'

      t.timestamps
    end

    add_index :push_rollups, :user_id
    add_index :push_rollups, :event
  end
end

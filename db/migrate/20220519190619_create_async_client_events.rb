class CreateAsyncClientEvents < ActiveRecord::Migration[6.1]
  def change
    create_table :async_client_events do |t|
      t.integer :user_id, null: false
      t.datetime :processed_at
      t.string :name, null: false
      t.jsonb :data, null: false, default: {}
      t.string :target, null: false

      t.timestamps
    end

    add_index :async_client_events, [:user_id, :processed_at]
  end
end

class AddSourcePolyToAsyncClientEvents < ActiveRecord::Migration[7.0]
  def change
    add_column :async_client_events, :obj_id, :bigint, null: true
    add_column :async_client_events, :obj_type, :string, null: true
    add_index :async_client_events, [:obj_id, :obj_type]
  end
end

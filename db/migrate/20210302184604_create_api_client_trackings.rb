class CreateApiClientTrackings < ActiveRecord::Migration[6.0]
  def change
    create_table :api_client_trackings do |t|
      t.integer :api_client_id, null: false
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.datetime :deactivated_at

      t.timestamps
    end

    add_index :api_client_trackings, :api_client_id
    add_index :api_client_trackings, %i[source_id source_type]
    add_index :api_client_trackings, :deactivated_at
  end
end

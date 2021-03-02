class CreateWebhookMessages < ActiveRecord::Migration[6.0]
  def change
    create_table :webhook_messages do |t|
      t.integer :api_client_id, null: false
      t.string :message, null: false
      t.jsonb :data, null: false, default: {}
      t.datetime :processed_at

      t.timestamps
    end

    add_column :api_clients, :webhook_url, :string
  end
end

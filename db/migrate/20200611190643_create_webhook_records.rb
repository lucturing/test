class CreateWebhookRecords < ActiveRecord::Migration[6.0]
  def change
    create_table :webhook_records do |t|
      t.jsonb :params
      t.string :source
      t.datetime :processed_at

      t.timestamps
    end

    add_index :webhook_records, %i[source processed_at]
  end
end

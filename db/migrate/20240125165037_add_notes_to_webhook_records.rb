class AddNotesToWebhookRecords < ActiveRecord::Migration[7.0]
  def change
    add_column :webhook_records, :notes, :string
  end
end

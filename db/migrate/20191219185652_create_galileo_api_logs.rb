class CreateGalileoApiLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :galileo_api_logs do |t|
      t.integer :source_id
      t.string :source_type
      t.string :status
      t.string :status_code
      t.jsonb :response_data

      t.timestamps
    end
  end
end

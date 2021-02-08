class CreateReports < ActiveRecord::Migration[6.0]
  def change
    create_table :reports do |t|
      t.integer :requester_id, null: false
      t.string :name
      t.string :requester_type
      t.datetime :processed_at
      t.string :output_url
      t.timestamps
    end
  end
end

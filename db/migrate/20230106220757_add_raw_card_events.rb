class AddRawCardEvents < ActiveRecord::Migration[6.1]
  def change
    create_table :raw_card_events do |t|
      t.references :card_event
      t.jsonb :raw_response

      t.timestamps null: false
    end
  end
end

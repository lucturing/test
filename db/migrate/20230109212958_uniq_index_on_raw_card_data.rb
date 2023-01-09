class UniqIndexOnRawCardData < ActiveRecord::Migration[6.1]
  def change
    remove_index :raw_card_events, :card_event_id
    add_index :raw_card_events, :card_event_id, unique: true
  end
end

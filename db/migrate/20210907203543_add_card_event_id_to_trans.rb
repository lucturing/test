class AddCardEventIdToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :card_event_id, :integer
    add_index :trans, :card_event_id
  end
end

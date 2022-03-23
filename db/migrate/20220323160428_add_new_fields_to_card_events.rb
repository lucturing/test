class AddNewFieldsToCardEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :card_events, :decline_reason, :string
    add_column :card_events, :network_created_at, :datetime
  end
end

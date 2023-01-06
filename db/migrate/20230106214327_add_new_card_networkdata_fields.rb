class AddNewCardNetworkdataFields < ActiveRecord::Migration[6.1]
  def change
    add_column :card_events, :pin_present, :boolean
    add_column :card_events, :pan_entry_mode, :string
  end
end

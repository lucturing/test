class AddAtmFieldsToCardEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :card_events, :atm_network, :string
    add_column :card_events, :atm_network_fee_in_cents, :integer
  end
end

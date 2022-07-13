class AddAtmFeesToCardEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :card_events, :eligible_fee_type, :string, null: false, default: 'none'
    add_column :card_events, :skip_fees, :boolean, null: false, default: false
    add_index :card_events, :eligible_fee_type
  end
end

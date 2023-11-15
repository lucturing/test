class AddRestrictedMidsToCardProducts < ActiveRecord::Migration[7.0]
  def change
    add_column :card_products, :restricted_mids, :text, array: true, null: false, default: []
  end
end

class AddPositionToCardProducts < ActiveRecord::Migration[7.0]
  def change
    add_column :card_products, :position, :integer, null: false, default: 0
    add_index :card_products, :position
  end
end

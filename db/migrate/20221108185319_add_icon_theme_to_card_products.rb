class AddIconThemeToCardProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :card_products, :icon_top_color, :string, null: false, default: '3EB579'
    add_column :card_products, :icon_bottom_color, :string, null: false, default: '0D342D'
  end
end

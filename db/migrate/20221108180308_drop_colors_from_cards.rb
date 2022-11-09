class DropColorsFromCards < ActiveRecord::Migration[6.1]
  def change
    remove_column :cards, :color
    remove_column :cards, :secondary_color
  end
end

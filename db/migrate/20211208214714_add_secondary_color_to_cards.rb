class AddSecondaryColorToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :secondary_color, :string
  end
end

class AddColorToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :color, :string
  end
end

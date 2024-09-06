class AddCardsPlusToCards < ActiveRecord::Migration[7.0]
  def change
    add_column :cards, :cards_plus, :boolean, default: false
  end
end

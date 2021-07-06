class AddShippedOnToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :shipped_on, :date
  end
end

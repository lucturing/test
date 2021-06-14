class AddCardProductIdToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :card_product_id, :integer
    add_index :cards, :card_product_id
  end
end

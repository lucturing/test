class RemoveUniqueFromCardProducts < ActiveRecord::Migration[6.1]
  def change
    remove_index :card_products, :external_id
  end
end

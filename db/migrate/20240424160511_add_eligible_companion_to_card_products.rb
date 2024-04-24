class AddEligibleCompanionToCardProducts < ActiveRecord::Migration[7.0]
  def change
    add_column :card_products, :eligible_companion, :boolean, null: false, default: false
    add_index :card_products, :eligible_companion
  end
end

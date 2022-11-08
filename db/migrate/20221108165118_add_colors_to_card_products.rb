class AddColorsToCardProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :card_products, :primary_color, :string
    add_column :card_products, :secondary_color, :string
    add_column :card_products, :eligible_joint, :boolean, default: false
    add_column :card_products, :eligible_individual, :boolean, default: false
    add_column :card_products, :internal_name, :string
  end
end

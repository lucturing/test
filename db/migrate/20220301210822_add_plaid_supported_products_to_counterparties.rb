class AddPlaidSupportedProductsToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :plaid_supported_products, :text, array: true, default: []
  end
end

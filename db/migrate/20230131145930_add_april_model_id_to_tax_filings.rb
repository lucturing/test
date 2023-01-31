class AddAprilModelIdToTaxFilings < ActiveRecord::Migration[6.1]
  def change
    add_column :tax_filings, :april_model_id, :string
  end
end

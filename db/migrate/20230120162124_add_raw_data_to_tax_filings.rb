class AddRawDataToTaxFilings < ActiveRecord::Migration[6.1]
  def change
    add_column :tax_filings, :raw_data, :jsonb, null: false, default: {}
  end
end

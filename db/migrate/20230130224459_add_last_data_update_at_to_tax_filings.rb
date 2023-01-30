class AddLastDataUpdateAtToTaxFilings < ActiveRecord::Migration[6.1]
  def change
    add_column :tax_filings, :last_data_update_at, :datetime
    add_index :tax_filings, :last_data_update_at
  end
end

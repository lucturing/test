class CaptureTaxAmountsOnTaxFilings < ActiveRecord::Migration[6.1]
  def change
    add_column :tax_filings, :federal_tax_liability, :integer
    add_column :tax_filings, :state_tax_liability, :integer
  end
end

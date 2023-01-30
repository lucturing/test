class AddOnlyFilingFederalToTaxFilings < ActiveRecord::Migration[6.1]
  def change
    add_column :tax_filings, :only_filing_federal, :boolean
  end
end

class AddBillingFieldsToTaxFilings < ActiveRecord::Migration[6.1]
  def change
    add_column :tax_filings, :billed_at, :datetime
    add_column :tax_filings, :billing_status, :string
    add_index :tax_filings, :billing_status
    add_index :tax_filings, :status
    add_index :tax_filings, :year
  end
end

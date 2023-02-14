class AddNextUpdateAtToTaxFilings < ActiveRecord::Migration[6.1]
  def change
    add_column :tax_filings, :next_update_at, :datetime
  end
end

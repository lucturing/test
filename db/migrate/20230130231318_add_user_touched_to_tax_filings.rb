class AddUserTouchedToTaxFilings < ActiveRecord::Migration[6.1]
  def change
    add_column :tax_filings, :user_touched, :boolean, default: false, null: false
  end
end

class AddMerchantCodeToBillCounterparty < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_counterparties, :merchant_code, :string
  end
end

class AddExternalAccountIdToBillCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_counterparties, :external_account_id, :string
  end
end

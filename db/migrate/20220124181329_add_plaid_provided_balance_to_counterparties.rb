class AddPlaidProvidedBalanceToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :plaid_provided_balance, :boolean, null: false, default: false
  end
end

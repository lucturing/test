class AddBalancesSupportedToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :balances_supported, :boolean, default: nil
  end
end

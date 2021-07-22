class AddClosingBalanceInCentsToSubaccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :subaccounts, :balance_in_cents_at_close, :integer
  end
end

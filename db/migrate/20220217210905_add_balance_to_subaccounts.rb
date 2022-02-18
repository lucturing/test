class AddBalanceToSubaccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :subaccounts, :balance_in_cents, :integer
  end
end

class AddClosedWithPositiveBalanceToAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :accounts, :current_balance_in_cents_at_close, :integer
  end
end

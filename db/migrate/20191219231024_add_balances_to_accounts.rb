class AddBalancesToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :balance, :integer, limit: 8, default: 0
    add_column :accounts, :balance_without_pending, :integer, limit: 8, default: 0
    add_column :accounts, :pending_adjustments, :integer, limit: 8, default: 0
    add_column :accounts, :pending_billpay, :integer, limit: 8, default: 0
    add_column :accounts, :pending_purchase, :integer, limit: 8, default: 0
  end
end

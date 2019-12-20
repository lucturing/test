class RenamePmtRefNoToAccountNumberInAccounts < ActiveRecord::Migration[6.0]
  def change
    remove_column :accounts, :pmt_ref_no
    add_column :accounts, :account_number, :integer, limit: 8, null: false
    add_index :accounts, :account_number
  end
end

class UpdateAccountsGoalsAndLedgerItems < ActiveRecord::Migration[6.1]
  def change
    rename_table :goals, :subaccounts
    rename_table :goal_ledger_items, :ledger_items

    rename_column :subaccounts, :goal_type, :purpose
    rename_column :ledger_items, :goal_id, :subaccount_id

    add_column :subaccounts, :type, :string
    add_column :account_ownerships, :role, :string, default: 'owner'

    drop_table :user_goals, {}

    Subaccount.update_all(type: 'Goal')
  end
end

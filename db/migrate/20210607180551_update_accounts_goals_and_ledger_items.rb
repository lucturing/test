class UpdateAccountsGoalsAndLedgerItems < ActiveRecord::Migration[6.1]
  def change
    rename_table :goals, :subaccounts
    rename_table :goal_ledger_items, :ledger_items

    rename_column :subaccounts, :goal_type, :purpose
    rename_column :ledger_items, :goal_id, :subaccount_id

    add_column :subaccounts, :account_id, :bigint
    add_column :subaccounts, :subaccount_type, :string
    add_column :account_ownerships, :role, :string, null: false
    add_column :account_ownerships, :tp_owner_id, :string

    drop_table :user_goals, {}
  end
end

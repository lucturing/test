class UpdateAccountsGoalsAndLedgerItems < ActiveRecord::Migration[6.1]
  def up
    rename_table :goals, :subaccounts
    rename_table :goal_ledger_items, :ledger_items

    rename_column :subaccounts, :goal_type, :purpose
    rename_column :ledger_items, :goal_id, :subaccount_id

    add_column :subaccounts, :type, :string
    add_column :account_ownerships, :role, :string, default: 'owner'

    drop_table :user_goals, {}

    Subaccount.update_all(type: 'Goal')
  end

  def down
    create_table :user_goals do |t|
      t.references :user, index: true
      t.references :goal, index: true
      t.timestamps null: false
    end

    Goal.find_each do |goal|
      params = goal.user_ids.map { |id| { user_id: id } }
      goal.user_goals.create(params)
    end

    remove_column :subaccounts, :type
    remove_column :account_ownerships, :role

    rename_column :subaccounts, :purpose, :goal_type
    rename_column :ledger_items, :subaccount_id, :goal_id

    rename_table :subaccounts, :goals
    rename_table :ledger_items, :goal_ledger_items
  end
end

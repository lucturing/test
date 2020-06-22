class AddLastCurrentBalanceToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts,
               :last_current_balance,
               :integer,
               null: false, default: 0
    add_column :accounts, :last_balance_updates_at, :datetime
  end
end

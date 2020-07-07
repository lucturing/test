class AddBalanceDataToCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :counterparties,
               :last_current_balance,
               :integer,
               default: 0, null: false
    add_column :counterparties,
               :last_available_balance,
               :integer,
               default: 0, null: false
    add_column :counterparties, :last_balance_updates_at, :datetime
    add_index :counterparties, :last_balance_updates_at
  end
end

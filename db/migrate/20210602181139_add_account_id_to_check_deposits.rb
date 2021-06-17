class AddAccountIdToCheckDeposits < ActiveRecord::Migration[6.1]
  def change
    add_column :check_deposits, :account_id, :integer
    add_index :check_deposits, :account_id
  end
end

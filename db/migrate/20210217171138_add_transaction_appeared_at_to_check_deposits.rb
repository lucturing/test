class AddTransactionAppearedAtToCheckDeposits < ActiveRecord::Migration[6.0]
  def change
    add_column :check_deposits, :transaction_appeared_at, :datetime
    add_index :check_deposits, :transaction_appeared_at
  end
end

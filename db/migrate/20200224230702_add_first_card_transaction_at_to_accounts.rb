class AddFirstCardTransactionAtToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :first_card_transaction_at, :datetime
    add_index :accounts, :first_card_transaction_at
  end
end

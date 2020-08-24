class AddLastTransactionPostedAtToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :last_transaction_posted_at, :datetime
  end
end

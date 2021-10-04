class AddMoreFieldsToExternalTransactions < ActiveRecord::Migration[6.1]
  def change
    add_column :external_transactions, :category_id, :string
    add_column :external_transactions, :merchant_name, :string
    add_column :external_transactions, :pending_transaction_id, :string
  end
end

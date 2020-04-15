class AddLastTransactionAtToCards < ActiveRecord::Migration[6.0]
  def change
    add_column :cards, :last_transaction_at, :datetime
    add_index :cards, :last_transaction_at
  end
end

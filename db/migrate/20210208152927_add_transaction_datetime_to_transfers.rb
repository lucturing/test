class AddTransactionDatetimeToTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :transaction_appeared_at, :datetime
    add_index :transfers, :transaction_appeared_at
  end
end

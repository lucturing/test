class ChangeTransferFromAmountColumn < ActiveRecord::Migration[6.1]
  def change
    rename_column :transfers, :from_balance_in_cents_at_create, :from_balance_in_cents_at_processing
  end
end

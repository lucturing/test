class AddRequireBalanceCheckToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :require_balance_check, :boolean, null: false, default: false
  end
end

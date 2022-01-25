class AddFromBalanceInCentsAtCreateToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :from_balance_in_cents_at_create, :integer
  end
end

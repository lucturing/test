class AddIncludeBillReserveToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :include_bill_reserve, :boolean
  end
end

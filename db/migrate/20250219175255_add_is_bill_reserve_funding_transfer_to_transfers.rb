class AddIsBillReserveFundingTransferToTransfers < ActiveRecord::Migration[7.0]
  def change
    add_column :transfers,
               :is_bill_reserve_funding_transfer,
               :boolean,
               default: false,
               null: false
  end
end

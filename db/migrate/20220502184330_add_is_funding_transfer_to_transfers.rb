class AddIsFundingTransferToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :is_account_funding_transfer, :boolean, null: false, default: false
  end
end

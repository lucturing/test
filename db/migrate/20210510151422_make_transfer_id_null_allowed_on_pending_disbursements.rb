class MakeTransferIdNullAllowedOnPendingDisbursements < ActiveRecord::Migration[
  6.1
]
  def change
    change_column :pending_disbursements, :transfer_id, :integer, null: true
  end
end

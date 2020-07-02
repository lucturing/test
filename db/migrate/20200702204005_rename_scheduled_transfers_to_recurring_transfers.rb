class RenameScheduledTransfersToRecurringTransfers < ActiveRecord::Migration[
  6.0
]
  def change
    rename_table :scheduled_transfers, :recurring_transfers
  end
end

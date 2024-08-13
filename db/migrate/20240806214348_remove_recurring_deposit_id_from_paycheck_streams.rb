class RemoveRecurringDepositIdFromPaycheckStreams < ActiveRecord::Migration[7.0]
  def change
    remove_column :paycheck_streams, :recurring_deposit_id, :bigint
  end
end

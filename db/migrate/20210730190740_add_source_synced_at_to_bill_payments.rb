class AddSourceSyncedAtToBillPayments < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments, :source_synced_at, :datetime
  end
end

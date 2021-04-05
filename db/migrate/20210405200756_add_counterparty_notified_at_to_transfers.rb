class AddCounterpartyNotifiedAtToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :counterparty_notified_at, :datetime
    add_index :transfers, :counterparty_notified_at
  end
end

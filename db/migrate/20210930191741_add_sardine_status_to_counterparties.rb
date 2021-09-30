class AddSardineStatusToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :sardine_synced_at, :datetime
    add_index :counterparties, :sardine_synced_at
  end
end

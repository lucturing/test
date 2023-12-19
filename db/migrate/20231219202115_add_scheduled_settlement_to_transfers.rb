class AddScheduledSettlementToTransfers < ActiveRecord::Migration[7.0]
  def change
    add_column :transfers, :scheduled_settlement, :datetime
  end
end

class AddRootAdjustmentIdToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :root_adjustment_id, :integer
    add_index :transfers, :root_adjustment_id, unique: true
  end
end

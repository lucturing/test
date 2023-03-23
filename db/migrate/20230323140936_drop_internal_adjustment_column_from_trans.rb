class DropInternalAdjustmentColumnFromTrans < ActiveRecord::Migration[6.1]
  def change
    drop_view :bill_history_items, revert_to_version: 4
    remove_column :trans, :internal_adjustment
    create_view :bill_history_items, version: 4
  end
end

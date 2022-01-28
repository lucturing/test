class AddInternalAdjustmentFlagToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :internal_adjustment, :boolean, null: false, default: false
  end
end

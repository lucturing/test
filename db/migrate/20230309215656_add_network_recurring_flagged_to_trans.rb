class AddNetworkRecurringFlaggedToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :network_recurring_flagged, :boolean, null: false, default: false
  end
end

class AddRecurringItemStreamIdToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :recurring_item_stream_id, :integer
    add_index :trans, :recurring_item_stream_id
  end
end

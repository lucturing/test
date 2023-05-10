class AddRecurringItemStreamIdToPaychecks < ActiveRecord::Migration[6.1]
  def change
    add_column :paychecks, :recurring_item_stream_id, :integer
    add_index :paychecks, :recurring_item_stream_id
  end
end

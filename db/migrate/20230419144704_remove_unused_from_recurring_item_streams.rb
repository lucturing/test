class RemoveUnusedFromRecurringItemStreams < ActiveRecord::Migration[6.1]
  def change
    remove_column :recurring_item_streams, :primary_date
    remove_column :recurring_item_streams, :secondary_date
  end
end

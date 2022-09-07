class UpdateBillHistoryItemsToVersion3 < ActiveRecord::Migration[6.1]
  def change
    update_view :bill_history_items, version: 3, revert_to_version: 2
  end
end

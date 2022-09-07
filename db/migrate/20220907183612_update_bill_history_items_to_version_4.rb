class UpdateBillHistoryItemsToVersion4 < ActiveRecord::Migration[6.1]
  def change
    update_view :bill_history_items, version: 4, revert_to_version: 3
  end
end

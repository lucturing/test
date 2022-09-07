class UpdateBillHistoryItemsToVersion2 < ActiveRecord::Migration[6.1]
  def change
    update_view :bill_history_items, version: 2, revert_to_version: 1
  end
end

class CreateBillHistoryItems < ActiveRecord::Migration[6.1]
  def change
    create_view :bill_history_items
  end
end

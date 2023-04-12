class BackfillRecurringItemStreamIdOnTrans < ActiveRecord::Migration[6.1]
  def change
    RecurringItemStream.where(source_type: 'Account').find_each do |stream|
      Tran.where(id: stream.transaction_ids).update_all(recurring_item_stream_id: stream.id)
    end
  end
end

class AddIndexForTxIdToIncomingAchDatum < ActiveRecord::Migration[7.0]
  def change
    add_index :incoming_ach_data, :original_transaction_id
  end
end

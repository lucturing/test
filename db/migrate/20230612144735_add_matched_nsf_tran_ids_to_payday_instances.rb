class AddMatchedNsfTranIdsToPaydayInstances < ActiveRecord::Migration[7.0]
  def change
    add_column :payday_instances, :matched_nsf_tran_ids, :text, array: true, default: [], null: false
  end
end

class AddPredictionItemIdToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :prediction_item_id, :integer
    add_index :trans, :prediction_item_id
  end
end

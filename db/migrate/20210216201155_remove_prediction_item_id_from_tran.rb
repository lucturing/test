class RemovePredictionItemIdFromTran < ActiveRecord::Migration[6.0]
  def change
    remove_column :trans, :prediction_item_id
  end
end

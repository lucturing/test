class MakeSourceUniqueOnPredictionItems < ActiveRecord::Migration[6.0]
  def change
    remove_index :prediction_items, %i[source_id source_type]
    add_index :prediction_items, %i[source_type source_id], unique: true
  end
end

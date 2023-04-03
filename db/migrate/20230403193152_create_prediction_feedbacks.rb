class CreatePredictionFeedbacks < ActiveRecord::Migration[6.1]
  def change
    create_table :prediction_feedbacks do |t|
      t.integer :user_id, null: false
      t.integer :prediction_item_id, null: false
      t.integer :possible_tran_id
      t.jsonb :response

      t.timestamps
    end

    add_index :prediction_feedbacks, :prediction_item_id
    add_index :prediction_feedbacks, :user_id
  end
end

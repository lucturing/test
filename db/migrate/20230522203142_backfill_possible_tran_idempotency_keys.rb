class BackfillPossibleTranIdempotencyKeys < ActiveRecord::Migration[7.0]
  def change
    PossibleTran.update_all("idempotency_key = prediction_item_id || '.' || occurred_at || '.' || account_id")

    remove_index :possible_trans, name: "dupe_check"
    add_index :possible_trans, :idempotency_key, unique: true
  end
end

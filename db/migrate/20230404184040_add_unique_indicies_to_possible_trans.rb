class AddUniqueIndiciesToPossibleTrans < ActiveRecord::Migration[6.1]
  def change
    add_index :possible_trans, [:prediction_item_id, :occurred_at, :account_id], unique: true, name: 'dupe_check'
  end
end

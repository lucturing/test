class AddInterestToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :interest, :boolean, default: false, null: false
    add_index :trans, :interest
  end
end

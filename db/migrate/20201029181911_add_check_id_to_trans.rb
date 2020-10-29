class AddCheckIdToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :check_deposit_id, :integer
    add_index :trans, :check_deposit_id
  end
end

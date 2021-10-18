class AddParentIdToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :parent_id, :integer
    add_index :trans, :parent_id
  end
end

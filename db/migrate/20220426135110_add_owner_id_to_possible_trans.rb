class AddOwnerIdToPossibleTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :possible_trans, :owner_id, :integer
  end
end

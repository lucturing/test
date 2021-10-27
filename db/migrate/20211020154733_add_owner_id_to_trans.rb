class AddOwnerIdToTrans < ActiveRecord::Migration[6.1]
  def change
    add_reference :trans, :owner
  end
end

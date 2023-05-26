class AddTranIdToPaydayInstances < ActiveRecord::Migration[7.0]
  def change
    add_column :payday_instances, :tran_id, :integer
    add_index :payday_instances, :tran_id
  end
end

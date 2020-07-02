class AddTpFieldsToTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :tp_id, :string
    add_index :transfers, :tp_id
  end
end

class AddMoreFieldsToTransForTp < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :tp_check_id, :string
    add_column :trans, :check_number, :string
    add_column :trans, :tp_type, :string
    add_column :trans, :wire, :string
    rename_column :trans, :wire_id, :tp_wire_id
  end
end

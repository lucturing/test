class AddFieldsToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :external_trace_id, :string
    add_column :trans, :extended_timestamp, :string
    add_column :trans, :related_transfer_ids, :text, array: true, null: false, default: []
  end
end

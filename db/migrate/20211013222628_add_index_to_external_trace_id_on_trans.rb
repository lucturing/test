class AddIndexToExternalTraceIdOnTrans < ActiveRecord::Migration[6.1]
  def change
    add_index :trans, :external_trace_id, unique: true
  end
end

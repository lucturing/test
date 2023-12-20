class DropCxComplaintUndisputedTrans < ActiveRecord::Migration[7.0]
  def change
    drop_table :cx_complaint_undisputed_trans
  end
end

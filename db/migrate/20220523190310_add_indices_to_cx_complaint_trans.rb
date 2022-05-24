class AddIndicesToCxComplaintTrans < ActiveRecord::Migration[6.1]
  def change
    add_index :cx_complaint_trans, :cx_complaint_id
    add_index :cx_complaint_trans, :tran_id
  end
end

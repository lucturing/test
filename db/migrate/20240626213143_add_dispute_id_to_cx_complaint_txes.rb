class AddDisputeIdToCxComplaintTxes < ActiveRecord::Migration[7.0]
  def change
    add_column :cx_complaint_trans, :dispute_id, :string
  end
end

class BackfillUndisputedComplaintTrans < ActiveRecord::Migration[7.0]
  def change
    CxComplaintTran.create!(
      CxComplaintUndisputedTran.all.map do |undisputed_tran|
        {
          cx_complaint_id: undisputed_tran.cx_complaint_id,
          tran_id: undisputed_tran.tran_id,
          relation_type: 'undisputed'
        }
      end
    )
  end
end

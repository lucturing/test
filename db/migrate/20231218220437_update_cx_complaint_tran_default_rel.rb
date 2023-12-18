class UpdateCxComplaintTranDefaultRel < ActiveRecord::Migration[7.0]
  def change
    change_column_default(
      :cx_complaint_trans, :relation_type, from: 'disputed', to: "submitted_for_chargeback"
    )
    CxComplaintTran.where(relation_type: 'disputed').update_all(relation_type: "submitted_for_chargeback")
    CxComplaintTran.where(relation_type: 'undisputed').update_all(relation_type: "not_submitted_for_chargeback")
  end
end

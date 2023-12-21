class UpdateCxComplaintTranEnumName < ActiveRecord::Migration[7.0]
  def change
    CxComplaintTran.where(relation_type: ['undisputed', 'not_submitted_for_chargeback']).update_all(relation_type: "unsubmitted_for_chargeback")
  end
end

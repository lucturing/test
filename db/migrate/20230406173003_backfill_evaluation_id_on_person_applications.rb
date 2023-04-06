class BackfillEvaluationIdOnPersonApplications < ActiveRecord::Migration[6.1]
  def change
    PersonApplication.all.find_each do |pa|
      pa.update(
        evaluation_id: pa.alloy_entity_token,
        kyced_at: pa.kyc_datum&.created_at || pa.account_application&.created_at
      )
      unless pa.kyc_status
        pa.update(kyc_status: pa.account_application.&.status)
      end
    end
  end
end

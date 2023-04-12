class BackfillEvaluationIdOnPersonApplications < ActiveRecord::Migration[6.1]
  def change
    # PersonApplication.all.find_each do |pa|
    #   pa.update(
    #     evaluation_id: pa.alloy_entity_token,
    #     kyced_at: pa.kyc_datum&.created_at || pa.account_applications.first&.created_at
    #   )
    #   unless pa.kyc_status
    #     pa.update(kyc_status: pa.account_applications.last&.status)
    #   end
    # end
  end
end

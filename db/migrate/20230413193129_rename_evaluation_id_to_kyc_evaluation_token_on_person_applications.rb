class RenameEvaluationIdToKycEvaluationTokenOnPersonApplications < ActiveRecord::Migration[6.1]
  def change
    rename_column :person_applications, :evaluation_id, :kyc_evaluation_token
  end
end

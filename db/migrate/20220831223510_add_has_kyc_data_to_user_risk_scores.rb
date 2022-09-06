class AddHasKycDataToUserRiskScores < ActiveRecord::Migration[6.1]
  def change
    add_column :user_risk_scores, :has_kyc_data, :boolean, null: false, default: false
    add_index :user_risk_scores, :has_kyc_data
    add_index :user_risk_scores, :total
    add_index :user_risk_scores, :risk
  end
end

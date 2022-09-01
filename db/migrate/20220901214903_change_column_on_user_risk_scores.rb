class ChangeColumnOnUserRiskScores < ActiveRecord::Migration[6.1]
  def change
    remove_column :user_risk_scores, :account_age_group, :account_age_score
    add_column :user_risk_scores, :account_age_score, :integer, null: false, default: 0
    add_column :user_risk_scores, :phone_match, :boolean, null: false, default: false
    add_column :user_risk_scores, :email_match, :boolean, null: false, default: false
    add_column :user_risk_scores, :oldest_account_created_at, :datetime
    add_column :user_risk_scores, :id_analytics_id_score, :integer
    add_column :user_risk_scores, :socure_raw_score, :decimal, precision: 5, scale: 5
    add_column :user_risk_scores, :socure_reasons, :text, array: true, null: false, default: []
    add_column :user_risk_scores, :id_analytics_reasons, :text, array: true, null: false, default: []
    add_column :user_risk_scores, :sardine_user_risk, :string
  end
end

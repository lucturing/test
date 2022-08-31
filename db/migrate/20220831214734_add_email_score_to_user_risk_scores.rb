class AddEmailScoreToUserRiskScores < ActiveRecord::Migration[6.1]
  def change
    add_column :user_risk_scores, :email_score, :integer
  end
end

class AddRiskToUserRiskScores < ActiveRecord::Migration[6.1]
  def change
    add_column :user_risk_scores, :risk, :string, null: false, default: 'high'

  end
end

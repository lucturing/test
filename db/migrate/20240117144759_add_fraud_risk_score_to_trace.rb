class AddFraudRiskScoreToTrace < ActiveRecord::Migration[7.0]
  def change
    add_column :traces, :fraud_risk_score, :integer
  end
end

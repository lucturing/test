class AddFraudRiskStatusToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :fraud_risk_status, :string
    add_index :transfers, :fraud_risk_status
  end
end


class AddFraudDataToAccountOwnerships < ActiveRecord::Migration[7.0]
  def change
    add_column :account_ownerships, :tx_risk_last_20, :integer
    add_column :account_ownerships, :tx_risk_last_10, :integer
    add_column :account_ownerships, :tx_risk_last_5, :integer
    add_column :account_ownerships, :tx_risk_last_1, :integer
  end
end

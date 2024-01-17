class AddFraudDataToAccountOwnerships < ActiveRecord::Migration[7.0]
  def change
    # Last 20 card transactions for a user across all cards they own, average 
    # Last 10 card transactions for a user across all cards they own, average 
    # Last 5 card transactions for a user across all cards they own, average 
    # Last(or current if we are in the auth loop making a decision) card transaction
    add_column :account_ownerships, :tx_risk_last_20, :integer
    add_column :account_ownerships, :tx_risk_last_10, :integer
    add_column :account_ownerships, :tx_risk_last_5, :integer
    add_column :account_ownerships, :tx_risk_last_1, :integer
  end
end

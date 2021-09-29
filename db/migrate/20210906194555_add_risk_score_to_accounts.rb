class AddRiskScoreToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :risk_score, :string, null: false, default: 'standard'
    add_index :accounts, :risk_score
  end
end

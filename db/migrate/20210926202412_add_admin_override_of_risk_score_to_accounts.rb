class AddAdminOverrideOfRiskScoreToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :risk_score_admin_override, :boolean, null: false, default: false
  end
end

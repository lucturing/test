class AddUserAgentToReferralLogs < ActiveRecord::Migration[6.1]
  def change
    add_column :referral_logs, :user_agent, :string
  end
end

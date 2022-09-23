class UpdateEngagmentMetricsColumnNames < ActiveRecord::Migration[6.1]
  def change
    rename_column :engagement_profiles, :card_decline_perc, :card_decline_percent
    rename_column :engagement_profiles, :monthly_avg_bill_reserve, :current_bill_reserve_balance
    rename_column :engagement_profiles, :total_goal_amount, :total_goal_balance
  end
end

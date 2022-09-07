class CreateEngagementProfiles < ActiveRecord::Migration[6.1]
  def change
    create_table :engagement_profiles do |t|
      t.references :source, polymorphic: true
      t.integer :monthly_avg_card_spend, default: 0
      t.integer :monthly_avg_tx_count, default: 0
      t.integer :monthly_avg_bill_reserve, default: 0
      t.integer :dd_tx_30_day_count, default: 0
      t.integer :sent_wire_count, default: 0
      t.integer :spend_from_tx_count, default: 0
      t.integer :total_goal_amount, default: 0
      t.datetime :first_vip_interest_paid_at
      t.integer :support_comment_30_day_count, default: 0
      t.integer :card_decline_perc, default: 0      
      
      t.timestamps null: false
    end
  end
end

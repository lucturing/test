class AddMonthlyPaidSpendToRevenueData < ActiveRecord::Migration[6.1]
  def change
    add_column :revenue_data, :paid_ad_spend_in_cents, :integer
  end
end

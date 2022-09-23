class ConvertAvgTxPerMonthToFloat < ActiveRecord::Migration[6.1]
  def change
    change_column :engagement_profiles, :monthly_avg_tx_count, :float, precision: 3
  end
end

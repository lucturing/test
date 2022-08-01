class UpdateDefaultInterestRateAugust < ActiveRecord::Migration[6.1]
  def change
    change_column :accounts, :default_interest_rate, :decimal, null: false, default: 0.0029, precision: 5, scale: 5
    Account.fbo.open.update_all(default_interest_rate: 0.0029) # 0.29%
    change_column :monthly_account_snapshots, :interest_rate, :decimal, null: false, default: 0.0029, precision: 5, scale: 5
  end
end

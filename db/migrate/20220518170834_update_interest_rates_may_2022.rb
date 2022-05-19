class UpdateInterestRatesMay2022 < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :interest_rate, :decimal, null: false, default: 0.002, precision: 5, scale: 5
    Account.fbo.update_all(interest_rate: 0.002) # 0.20%
  end
end

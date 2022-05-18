class UpdateInterestRatesMay2022 < ActiveRecord::Migration[6.1]
  def change
    Account.fbo.update_all(interest_rate: 0.002) # 0.20%
  end
end

class UpdateDefaultInterstRateOnAccountsToZero < ActiveRecord::Migration[7.0]
  def change
    Account.update_all(default_interest_rate: 0)
  end
end

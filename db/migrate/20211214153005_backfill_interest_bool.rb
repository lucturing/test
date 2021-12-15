class BackfillInterestBool < ActiveRecord::Migration[6.1]
  def change
    Tran.where(name: InternalAdjustment::INTEREST_TX_NAME).update_all(interest: true)
  end
end

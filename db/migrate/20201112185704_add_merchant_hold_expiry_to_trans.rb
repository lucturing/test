class AddMerchantHoldExpiryToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :merchant_hold_expires_at, :datetime
  end
end

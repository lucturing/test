class DontRequireMerchantIdOnCardEvents < ActiveRecord::Migration[6.1]
  def change
    change_column :card_events, :merchant_id, :integer, null: true
  end
end

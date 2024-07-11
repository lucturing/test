class AddAtmCardLimitsToBank < ActiveRecord::Migration[7.0]
  def change
    add_column :banks, :min_day_physical_card_atm_withdrawal_limit, :integer, null: false, default: 50000
    add_column :banks, :standard_day_physical_card_atm_withdrawal_limit, :integer, null: false, default: 50000
    add_column :banks, :vip_day_physical_card_atm_withdrawal_limit, :integer, null: false, default: 50000
  end
end

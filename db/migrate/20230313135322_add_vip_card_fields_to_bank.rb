class AddVipCardFieldsToBank < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :vip_day_physical_card_limit, :integer, null: false, default: 500000
    add_column :banks, :vip_day_virtual_card_limit, :integer, null: false, default: 500000
  end
end

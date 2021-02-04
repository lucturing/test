class AddBillReserveWindowDaysToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts,
               :bill_reserve_window_days,
               :integer,
               null: false, default: 14
  end
end

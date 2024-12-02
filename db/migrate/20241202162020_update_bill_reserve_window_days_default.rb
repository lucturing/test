class UpdateBillReserveWindowDaysDefault < ActiveRecord::Migration[7.0]
  def change
    change_column_default(:accounts,
                          :bill_reserve_window_days,
                          from: 14,
                          to: 31)
  end
end

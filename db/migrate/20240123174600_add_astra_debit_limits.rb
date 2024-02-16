class AddAstraDebitLimits < ActiveRecord::Migration[7.0]
  def change
    add_column :banks, :min_day_astra_ach_debit_limit, :integer, null: false, default: 100000
    add_column :banks, :min_week_astra_ach_debit_limit, :integer, null: false, default: 100000
    add_column :banks, :min_month_astra_ach_debit_limit, :integer, null: false, default: 100000
    add_column :banks, :standard_day_astra_ach_debit_limit, :integer, null: false, default: 100000
    add_column :banks, :standard_week_astra_ach_debit_limit, :integer, null: false, default: 100000
    add_column :banks, :standard_month_astra_ach_debit_limit, :integer, null: false, default: 100000
  end
end

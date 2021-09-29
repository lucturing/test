class AddDefaultLimitsToBanks < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :standard_day_ach_credit_limit, :integer
    add_column :banks, :standard_day_ach_debit_limit, :integer
    add_column :banks, :standard_day_wire_limit, :integer
    add_column :banks, :standard_day_mrdc_limit, :integer
    add_column :banks, :standard_week_ach_credit_limit, :integer
    add_column :banks, :standard_week_ach_debit_limit, :integer
    add_column :banks, :standard_week_wire_limit, :integer
    add_column :banks, :standard_week_mrdc_limit, :integer
    add_column :banks, :standard_month_ach_credit_limit, :integer
    add_column :banks, :standard_month_ach_debit_limit, :integer
    add_column :banks, :standard_month_wire_limit, :integer
    add_column :banks, :standard_month_mrdc_limit, :integer
    add_column :banks, :standard_day_physical_card_limit, :integer
    add_column :banks, :standard_day_virtual_card_limit, :integer
    
    add_column :banks, :min_day_ach_credit_limit, :integer
    add_column :banks, :min_day_ach_debit_limit, :integer
    add_column :banks, :min_day_wire_limit, :integer
    add_column :banks, :min_day_mrdc_limit, :integer
    add_column :banks, :min_week_ach_credit_limit, :integer
    add_column :banks, :min_week_ach_debit_limit, :integer
    add_column :banks, :min_week_wire_limit, :integer
    add_column :banks, :min_week_mrdc_limit, :integer
    add_column :banks, :min_month_ach_credit_limit, :integer
    add_column :banks, :min_month_ach_debit_limit, :integer
    add_column :banks, :min_month_wire_limit, :integer
    add_column :banks, :min_month_mrdc_limit, :integer
    add_column :banks, :min_day_physical_card_limit, :integer
    add_column :banks, :min_day_virtual_card_limit, :integer

    

    Bank.find_by(name: 'LendingClub Bank').update(
      standard_day_ach_credit_limit: 1000000,
      standard_day_ach_debit_limit: 1000000,
      standard_day_wire_limit: 1000000,
      standard_day_mrdc_limit: 2500000,
      standard_week_ach_credit_limit: 7000000,
      standard_week_ach_debit_limit: 7000000,
      standard_week_wire_limit: 100000000,
      standard_week_mrdc_limit: 17500000,
      standard_month_ach_credit_limit: 100000000,
      standard_month_ach_debit_limit: 100000000,
      standard_month_wire_limit: 100000000,
      standard_month_mrdc_limit: 75000000,
      standard_day_physical_card_limit: 100000,
      standard_day_virtual_card_limit: 100000,
      min_day_ach_credit_limit: 1000000,
      min_day_ach_debit_limit: 1000000,
      min_day_wire_limit: 1000000,
      min_day_mrdc_limit: 2500000,
      min_week_ach_credit_limit: 7000000,
      min_week_ach_debit_limit: 7000000,
      min_week_wire_limit: 100000000,
      min_week_mrdc_limit: 17500000,
      min_month_ach_credit_limit: 100000000,
      min_month_ach_debit_limit: 100000000,
      min_month_wire_limit: 100000000,
      min_month_mrdc_limit: 75000000,
      min_day_physical_card_limit: 100000,
      min_day_virtual_card_limit: 100000
    )

    Bank.find_by(name: 'Piermont Bank').update(
      standard_day_ach_credit_limit: 500000,
      standard_day_ach_debit_limit: 500000,
      standard_day_wire_limit: 500000,
      standard_day_mrdc_limit: 2500000,
      standard_week_ach_credit_limit: 100000000,
      standard_week_ach_debit_limit: 1000000,
      standard_week_wire_limit: 1000000,
      standard_week_mrdc_limit: 100000000,
      standard_month_ach_credit_limit: 100000000,
      standard_month_ach_debit_limit: 2000000,
      standard_month_wire_limit: 2000000,
      standard_month_mrdc_limit: 100000000,
      standard_day_physical_card_limit: 100000,
      standard_day_virtual_card_limit: 100000,
      min_day_ach_credit_limit: 2000000,
      min_day_ach_debit_limit: 2000000,
      min_day_wire_limit: 2500000,
      min_day_mrdc_limit: 100000000,
      min_week_ach_credit_limit: 4000000,
      min_week_ach_debit_limit: 4000000,
      min_week_wire_limit: 5000000,
      min_week_mrdc_limit: 100000000,
      min_month_ach_credit_limit: 8000000,
      min_month_ach_debit_limit: 8000000,
      min_month_wire_limit: 10000000,
      min_month_mrdc_limit: 100000000,
      min_day_physical_card_limit: 100000000,
      min_day_virtual_card_limit: 100000000
    )
  end
end

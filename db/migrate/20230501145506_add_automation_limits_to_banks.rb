class AddAutomationLimitsToBanks < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :min_day_automation_ach_credit_limit, :integer
    add_column :banks, :min_week_automation_ach_credit_limit, :integer
    add_column :banks, :min_month_automation_ach_credit_limit, :integer
    add_column :banks, :standard_day_automation_ach_credit_limit, :integer
    add_column :banks, :standard_week_automation_ach_credit_limit, :integer
    add_column :banks, :standard_month_automation_ach_credit_limit, :integer

    Bank.where(active: true).update_all(
      min_day_automation_ach_credit_limit: 4000000,
      min_week_automation_ach_credit_limit: 8000000,
      min_month_automation_ach_credit_limit: 16000000,
      standard_day_automation_ach_credit_limit:1000000,
      standard_week_automation_ach_credit_limit: 2000000,
      standard_month_automation_ach_credit_limit: 4000000
    )
  end
end

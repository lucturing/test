class AddCheckIssueLimitsToBanks < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :standard_day_check_issue_limit, :integer
    add_column :banks, :standard_week_check_issue_limit, :integer
    add_column :banks, :standard_month_check_issue_limit, :integer
    
    add_column :banks, :min_day_check_issue_limit, :integer
    add_column :banks, :min_week_check_issue_limit, :integer
    add_column :banks, :min_month_check_issue_limit, :integer

    Bank.find_by(name: 'Piermont Bank')&.update(
      standard_day_check_issue_limit: 10_000_00,
      standard_week_check_issue_limit: 70_000_00,
      standard_month_check_issue_limit: 1_000_000_00,
      min_day_check_issue_limit: 10_000_00,
      min_week_check_issue_limit: 70_000_00,
      min_month_check_issue_limit: 1_000_000_00
    )
  end
end

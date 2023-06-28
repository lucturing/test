class AddZetaPayLimitsToBanks < ActiveRecord::Migration[7.0]
  def change
    add_column :banks, :min_day_zeta_pay_limit, :integer
    add_column :banks, :min_week_zeta_pay_limit, :integer
    add_column :banks, :min_month_zeta_pay_limit, :integer
    add_column :banks, :standard_day_zeta_pay_limit, :integer
    add_column :banks, :standard_week_zeta_pay_limit, :integer
    add_column :banks, :standard_month_zeta_pay_limit, :integer

    Bank
      .where(active: true)
      .update_all(
        min_day_zeta_pay_limit: 1_000_00,
        min_week_zeta_pay_limit: 2_000_00,
        min_month_zeta_pay_limit: 6_000_00,
        standard_day_zeta_pay_limit: 500_00,
        standard_week_zeta_pay_limit: 1_000_00,
        standard_month_zeta_pay_limit: 4_000_00
      )
  end
end

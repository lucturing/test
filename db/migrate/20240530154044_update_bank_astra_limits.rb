class UpdateBankAstraLimits < ActiveRecord::Migration[7.0]
  def change
    Bank.all.map do |bank|
      bank.update(
        min_day_astra_ach_credit_limit: 1000_00,
        min_week_astra_ach_credit_limit: 100_000_00,
        min_month_astra_ach_credit_limit: 100_000_00,
        min_day_astra_ach_debit_limit: 1000_00,
        min_week_astra_ach_debit_limit: 2000_00,
        min_month_astra_ach_debit_limit: 5000_00,
        standard_day_astra_ach_credit_limit: 100000,
        standard_week_astra_ach_credit_limit: 100_000_00,
        standard_month_astra_ach_credit_limit: 100_000_00,
        standard_day_astra_ach_debit_limit: 200_00,
        standard_week_astra_ach_debit_limit: 200_00,
        standard_month_astra_ach_debit_limit: 500_00,
      )
    end
  end
end

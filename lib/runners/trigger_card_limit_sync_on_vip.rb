MonthlyAccountSnapshot
  .where(dd_payroll: true, month: Date.today.month, year: Date.today.year)
  .map { |mas| mas.account.update_card_limits }

MonthlyAccountSnapshot
  .where(
    dd_payroll: true,
    month: 1.month.from_now.month,
    year: 1.month.from_now.year
  )
  .map { |mas| mas.account.update_card_limits }

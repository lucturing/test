MonthlyAccountSnapshot
  .where(month: 9, year: 2022)
  .find_each do |mas|
    Accounts::InterestPayout.new(
      account: mas.account,
      amount_in_cents: mas.interest_amount_in_cents,
      month: mas.month,
      year: mas.year,
      subcode: dd_payroll ? 'vip' : 'standard'
    )
  end

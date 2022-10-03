# update every open fbo account's default rate to the new default.
Account.fbo.not_closed.not_pending_closure.update_all(
  default_interest_rate: Account::DEFAULT_INTEREST_RATE
)

# October gets the new rate applied.
# Because we're already into November, and DD's have already posted
# we need to update the pre-qualified November snaps.
[10, 11].map do |month|
  MonthlyAccountSnapshot
    .where(month: month, year: 2022, dd_payroll: true)
    .update_all(interest_rate: Account::DD_TIER_INTEREST_RATE)
  MonthlyAccountSnapshot
    .where(month: month, year: 2022, dd_payroll: [false, nil])
    .update_all(interest_rate: Account::DEFAULT_INTEREST_RATE)
end

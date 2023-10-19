set =
  MonthlyAccountSnapshot
    .where.not(dd_payroll_set_at: nil)
    .group_by(&:account_id)
total = set.keys.count
i = 0
set.map do |account_id, snaps|
  i += 1
  puts "#{i} / #{total}"
  account = Account.find(account_id)
  snaps.map do |snap|
    date = snap.dd_payroll_set_at
    to_update =
      account.monthly_account_snapshots.find_by(
        month: date.month,
        year: date.year
      )
    to_update.update(is_vip: true) if to_update && !to_update.is_vip
  end
end

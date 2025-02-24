total = Account.open.count

Account.open.find_each.with_index do |account, i|
  puts "#{i + 1} / #{total}"

  account.update_bill_reserve_onboarding_status(skip_update: true)
end

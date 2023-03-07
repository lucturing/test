feature = TeamFeature.find_by(name: TeamFeature::SMART_BILLS)
accounts =
  Account
    .where(
      id:
        Bill
          .active
          .where(reserve_mode: 'smart')
          .distinct(:account_id)
          .pluck(:account_id)
    )
    .includes(:users)
ct = accounts.count
idx = 0
accounts.find_each do |account|
  idx += 1
  puts "Updating #{idx} / #{ct}"
  account.users.map { |user| feature.enable_for(owner: user) }
end

Account.miser.find_each do |account|
  account.rules.update_all(account_ids: [account.id])
end
